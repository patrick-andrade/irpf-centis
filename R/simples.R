# Rendimentos de sócio ou titular de empresa do Simples Nacional.
#
# A coluna `simple_business_income` é a distribuição isenta ao sócio, sem
# pró-labore, aluguéis e serviços; o pró-labore é tributável e fica nos
# rendimentos de pessoa jurídica. Duas leituras:
#
# - Na ordenação RB4, onde o Simples pesa na distribuição da renda e o que ele
#   substitui no meio-alto (salário).
# - Na ordenação RB9 (Tabela X), que ordena as declarações pelo próprio valor do
#   Simples: quantos recebem, quanto concentram e quanto pagam. A renda de cada
#   grupo é a RB4 reconstruída pelas colunas, porque o grupo não é da RB4.
#
# A carga soma o imposto do ajuste e, quando a tabela de alíquota efetiva traz
# a estimativa (`tax_exclusive_est`), o imposto exclusivo na fonte. A camada
# corporativa (IRPJ/CSLL atribuídos ao lucro distribuído) usa as premissas de
# config/schema/simples-premissas.csv.

simples_colunas <- c(
  "taxable_legal_holder", "taxable_legal_dependents", "rent_individual_foreign",
  "other_individual_foreign", "rural_taxable", "other_taxable",
  "thirteenth_salary", "financial_income", "capital_gains", "profit_sharing",
  "accumulated_income", "variable_income", "interest_on_equity", "other_exclusive",
  "dividends", "simple_business_income", "retirement_over_65", "rural_exempt",
  "special_pension", "termination_indemnity", "savings_income", "capital_reserves",
  "other_exempt", "tax_due"
)

simples_grupos_rb4_def <- list(
  "P0-50" = 1:50, "P50-90" = 51:90, "P90-99" = 91:99,
  "Top 1%" = c(101:109, 111:120), "Top 0,1%" = 111:120,
  "Total" = c(1:99, 101:109, 111:120)
)

simples_premissas <- function() {
  p <- read_schema("simples-premissas")
  stats::setNames(as.list(p$valor), p$premissa_id)
}

# Folhas disjuntas com as colunas necessárias em formato largo (valores
# nominais) e a renda RB4 reconstruída. Campo ausente vira zero só aqui, na
# soma da renda: um campo não divulgado não carrega renda para o grupo.
simples_folhas <- function(distribution_bins, income_components, ranking, effective_tax = NULL) {
  chaves <- c("year", "geo_level", "geo_code", "ranking_id", "bin_code")
  bins <- leaf_distribution(distribution_bins) |>
    dplyr::filter(.data$ranking_id == .env$ranking) |>
    dplyr::select(dplyr::all_of(chaves), "share_lower", "share_upper", "contributors",
                  "rank_upper", "rank_sum", "deflator_to_2024")
  largo <- income_components |>
    dplyr::filter(.data$ranking_id == .env$ranking, .data$component_id %in% simples_colunas) |>
    dplyr::group_by(dplyr::across(dplyr::all_of(chaves)), .data$component_id) |>
    dplyr::summarise(valor = sum(.data$value_nominal, na.rm = TRUE), .groups = "drop") |>
    tidyr::pivot_wider(names_from = "component_id", values_from = "valor", values_fill = 0)
  for (col in setdiff(simples_colunas, names(largo))) largo[[col]] <- 0
  d <- dplyr::inner_join(bins, largo, by = chaves)
  soma <- function(cols) rowSums(as.matrix(d[, cols, drop = FALSE]), na.rm = TRUE)
  d$renda <- soma(setdiff(simples_colunas, "tax_due"))
  d$pj <- d$taxable_legal_holder + d$taxable_legal_dependents
  d$tax_exclusive_est <- 0
  if (!is.null(effective_tax) && "tax_exclusive_est" %in% names(effective_tax)) {
    excl <- effective_tax |>
      dplyr::filter(.data$ranking_id == .env$ranking) |>
      dplyr::select(dplyr::all_of(chaves), est = "tax_exclusive_est")
    d <- dplyr::left_join(d, excl, by = chaves)
    d$tax_exclusive_est <- dplyr::coalesce(d$est, 0)
    d$est <- NULL
  }
  d
}

simples_tem_exclusivo <- function(effective_tax) {
  !is.null(effective_tax) && "tax_exclusive_est" %in% names(effective_tax)
}

# Carga sobre a renda: imposto do ajuste + exclusivo estimado, sobre a renda
# acrescida do exclusivo (o declarado é líquido). As camadas corporativas
# acrescentam o IRPJ/CSLL atribuído ao numerador e ao denominador.
simples_carga <- function(d, premissas = simples_premissas(), renda = "renda") {
  ts <- premissas$irpj_csll_simples
  td <- premissas$irpj_csll_dividendos
  bruta <- d[[renda]] + d$tax_exclusive_est
  pf <- d$tax_due + d$tax_exclusive_est
  corp_s <- d$simple_business_income * ts / (1 - ts)
  corp_d <- d$dividends * td / (1 - td)
  razao <- function(a, b) ifelse(is.finite(b) & b > 0, a / b, NA_real_)
  d$aliq_pf <- razao(pf, bruta)
  d$aliq_pf_simples <- razao(pf + corp_s, bruta + corp_s)
  d$aliq_total <- razao(pf + corp_s + corp_d, bruta + corp_s + corp_d)
  d
}

somar_grupo <- function(d, codigos, por = c("year", "geo_level", "geo_code")) {
  cols <- c("contributors", "rank_sum", "renda", "pj", "simple_business_income", "dividends",
            "tax_due", "tax_exclusive_est")
  d |>
    dplyr::filter(.data$bin_code %in% codigos) |>
    dplyr::group_by(dplyr::across(dplyr::all_of(por))) |>
    dplyr::summarise(dplyr::across(dplyr::all_of(cols), ~ sum(.x, na.rm = TRUE)),
                     deflator_to_2024 = dplyr::first(.data$deflator_to_2024), .groups = "drop")
}

# ---------------------------------------------------------------------------
# Ordenação RB4
# ---------------------------------------------------------------------------

# Parcela do Simples, dos rendimentos de PJ e dos dividendos na RB4 de cada
# folha. O denominador é a soma publicada do ranking.
simples_por_centil <- function(distribution_bins, income_components) {
  simples_folhas(distribution_bins, income_components, "RB4") |>
    dplyr::filter(.data$geo_level %in% c("national", "state")) |>
    dplyr::transmute(
      .data$year, .data$geo_code, .data$bin_code, .data$share_upper,
      simples_share = ifelse(.data$rank_sum > 0, .data$simple_business_income / .data$rank_sum, NA_real_),
      pj_share = ifelse(.data$rank_sum > 0, .data$pj / .data$rank_sum, NA_real_),
      dividendos_share = ifelse(.data$rank_sum > 0, .data$dividends / .data$rank_sum, NA_real_)
    ) |>
    dplyr::arrange(.data$geo_code, .data$year, .data$share_upper)
}

# Grupos agregados da RB4: composição, onde está o Simples e valores médios por
# declaração em R$ de 2024.
simples_grupos_rb4 <- function(distribution_bins, income_components) {
  folhas <- simples_folhas(distribution_bins, income_components, "RB4") |>
    dplyr::filter(.data$geo_level %in% c("national", "state"))
  grupos <- purrr::imap_dfr(simples_grupos_rb4_def, function(codigos, nome) {
    dplyr::mutate(somar_grupo(folhas, codigos), grupo = nome)
  })
  totais <- grupos[grupos$grupo == "Total", c("year", "geo_code", "rank_sum", "simple_business_income")]
  names(totais)[3:4] <- c("rb4_total", "simples_total")
  grupos |>
    dplyr::left_join(totais, by = c("year", "geo_code")) |>
    dplyr::transmute(
      .data$year, .data$geo_code, .data$grupo, .data$contributors,
      simples_share = .data$simple_business_income / .data$rank_sum,
      pj_share = .data$pj / .data$rank_sum,
      dividendos_share = .data$dividends / .data$rank_sum,
      fatia_simples = .data$simple_business_income / .data$simples_total,
      fatia_renda = .data$rank_sum / .data$rb4_total,
      renda_media_real = .data$rank_sum * .data$deflator_to_2024 / .data$contributors,
      pj_medio_real = .data$pj * .data$deflator_to_2024 / .data$contributors,
      simples_medio_real = .data$simple_business_income * .data$deflator_to_2024 / .data$contributors,
      dividendos_medio_real = .data$dividends * .data$deflator_to_2024 / .data$contributors,
      simples_total_real = .data$simple_business_income * .data$deflator_to_2024
    )
}

# ---------------------------------------------------------------------------
# Ordenação RB9 (Tabela X)
# ---------------------------------------------------------------------------

# Declarações e valor acima de um limiar (nominal), com interpolação linear
# dentro do grupo de corte: pessoas uniformes entre os limites e valor médio no
# ponto médio. No grupo aberto do topo não há limite superior útil: NA.
simples_acima_de <- function(folhas_ordenadas, limiar) {
  f <- folhas_ordenadas
  inferior <- c(0, utils::head(f$rank_upper, -1))
  aberto <- f$bin_code == max(f$bin_code)
  if (!is.finite(limiar) || limiar >= inferior[aberto]) return(c(n = NA_real_, valor = NA_real_))
  frac <- ifelse(inferior >= limiar, 1, ifelse(f$rank_upper <= limiar, 0, (f$rank_upper - limiar) / (f$rank_upper - inferior)))
  valor <- ifelse(frac == 1, f$rank_sum, f$contributors * frac * (limiar + f$rank_upper) / 2)
  c(n = sum(f$contributors * frac), valor = sum(valor))
}

# Quem recebe. Na RB9, ~94% das declarações têm Simples igual a zero e ficam
# empatadas, numa ordem que não segue a renda; o grupo de fronteira mistura
# recebedores e não recebedores. O número de recebedores sai como faixa:
# mínimo com todos os recebedores da fronteira no limite superior do grupo,
# central com valores uniformes entre 0 e esse limite, máximo com o grupo todo.
simples_recebedores <- function(distribution_bins, premissas = simples_premissas()) {
  folhas <- leaf_distribution(distribution_bins) |>
    dplyr::filter(.data$ranking_id == "RB9", .data$geo_level %in% c("national", "state")) |>
    dplyr::arrange(.data$geo_code, .data$year, .data$bin_code)
  defl_base <- function(ano_base) {
    v <- folhas$deflator_to_2024[folhas$year == ano_base]
    if (length(v) == 0L) NA_real_ else v[[1]]
  }
  defl_alto <- defl_base(2022)
  blocos <- split(folhas, list(folhas$year, folhas$geo_code), drop = TRUE)
  purrr::map_dfr(blocos, function(f) {
    anterior <- c(0, utils::head(f$rank_upper, -1))
    fronteira <- which(f$rank_upper > 0 & anterior == 0)
    cheios <- sum(f$contributors[anterior > 0])
    defl <- f$deflator_to_2024[[1]]
    if (length(fronteira) == 1L) {
      fb <- f[fronteira, ]
      frac_min <- min(1, fb$rank_sum / fb$contributors / fb$rank_upper)
      frac_central <- min(1, 2 * frac_min)
      n_fronteira <- fb$contributors
      bin_fronteira <- fb$bin_code
    } else {
      frac_min <- frac_central <- 0
      n_fronteira <- 0
      bin_fronteira <- NA_integer_
    }
    total <- sum(f$rank_sum)
    alto <- simples_acima_de(f, premissas$limiar_simples_alto * defl_alto / defl)
    milhao <- simples_acima_de(f, premissas$limiar_simples_milhao / defl)
    central <- cheios + n_fronteira * frac_central
    tibble::tibble(
      year = f$year[[1]], geo_code = f$geo_code[[1]],
      declarantes = sum(f$contributors),
      grupo_fronteira = bin_fronteira,
      recebedores_min = cheios + n_fronteira * frac_min,
      recebedores = central,
      recebedores_max = cheios + n_fronteira,
      recebedores_share = central / sum(f$contributors),
      simples_total_real = total * defl,
      simples_medio_real = ifelse(central > 0, total * defl / central, NA_real_),
      acima_alto = alto[["n"]], acima_alto_share = alto[["valor"]] / total,
      acima_milhao = milhao[["n"]], acima_milhao_share = milhao[["valor"]] / total
    )
  }) |>
    dplyr::arrange(.data$geo_code, .data$year)
}

simples_rotulos_rb9 <- function(codigo) {
  dplyr::case_when(
    codigo <= 99 ~ paste0("Centil ", codigo),
    codigo == 100 ~ "Top 1%",
    codigo == 110 ~ "Top 0,1%",
    codigo %in% 101:109 ~ paste0("Top 1%, décimo ", codigo - 100),
    TRUE ~ NA_character_
  )
}

# Aproximação do imposto de um assalariado puro com renda anual `renda`
# (nominal, 13 salários) no ano-calendário `ano`. Base: 12 salários menos o
# maior entre o INSS do empregado e o desconto simplificado. Com `com_13`, o
# 13º paga a mesma alíquota média (o imposto exclusivo dele); sem, só o ajuste
# anual entra, como no imposto devido das tabelas da Receita.
aliquota_assalariado <- function(renda, ano, com_13 = TRUE, tabela = read_schema("irpf-tabela-anual"),
                                 premissas = simples_premissas()) {
  vapply(seq_along(renda), function(i) {
    t <- tabela[tabela$year == ano[[i]], , drop = FALSE]
    t <- t[order(t$faixa), , drop = FALSE]
    y <- renda[[i]]
    if (nrow(t) == 0L || !is.finite(y) || y <= 0) return(NA_real_)
    base12 <- y * 12 / 13
    inss <- min(premissas$aliquota_inss_empregado * base12, 12 * t$inss_teto_mensal[[1]])
    simplificado <- min(0.2 * base12, t$limite_desconto_simplificado[[1]])
    base <- base12 - max(inss, simplificado)
    k <- findInterval(base, t$limite_superior[!is.na(t$limite_superior)], left.open = TRUE) + 1L
    imposto <- max(0, base * t$aliquota[[k]] - t$parcela_deduzir[[k]])
    if (com_13) imposto <- imposto * 13 / 12
    imposto / y
  }, numeric(1))
}

# Salário mensal (nominal) de um assalariado puro com a mesma carga.
salario_equivalente <- function(aliquota, ano, com_13 = TRUE, ...) {
  if (!is.finite(aliquota)) return(NA_real_)
  f <- function(s) aliquota_assalariado(13 * s, ano, com_13 = com_13, ...) - aliquota
  if (f(1000) > 0 || f(1e6) < 0) return(NA_real_)
  stats::uniroot(f, c(1000, 1e6), tol = 0.5)$root
}

# Grupos do topo da RB9, Brasil: composição da renda e carga, ao lado do
# assalariado puro e do grupo da RB4 de renda média mais próxima. O 0,01%
# (grupo 120) não sai isolado: concentra declarações com Simples muito acima
# do teto de faturamento do regime. Ele entra no agregado do top 0,1%.
simples_grupos_rb9 <- function(distribution_bins, income_components, effective_tax = NULL,
                               premissas = simples_premissas(), tabela = read_schema("irpf-tabela-anual")) {
  com_13 <- simples_tem_exclusivo(effective_tax)
  rb9 <- simples_folhas(distribution_bins, income_components, "RB9", effective_tax) |>
    dplyr::filter(.data$geo_code == "BR")
  grupos <- dplyr::bind_rows(
    rb9 |> dplyr::filter(.data$bin_code %in% c(97:99, 101:109)) |>
      dplyr::select("year", "bin_code", "contributors", "rank_sum", "renda", "pj", "simple_business_income",
                    "dividends", "tax_due", "tax_exclusive_est", "deflator_to_2024"),
    dplyr::mutate(somar_grupo(rb9, c(101:109, 111:120), "year"), bin_code = 100L),
    dplyr::mutate(somar_grupo(rb9, 111:120, "year"), bin_code = 110L)
  ) |>
    simples_carga(premissas) |>
    dplyr::mutate(
      grupo = simples_rotulos_rb9(.data$bin_code),
      ordem = dplyr::case_when(.data$bin_code == 100 ~ 99.5, .data$bin_code == 110 ~ 109.5, TRUE ~ as.numeric(.data$bin_code)),
      renda_media = .data$renda / .data$contributors,
      renda_media_real = .data$renda_media * .data$deflator_to_2024,
      simples_medio_real = .data$simple_business_income * .data$deflator_to_2024 / .data$contributors,
      simples_share_renda = .data$simple_business_income / .data$renda,
      pj_share_renda = .data$pj / .data$renda,
      dividendos_share_renda = .data$dividends / .data$renda,
      aliq_assalariado = aliquota_assalariado(.data$renda_media, .data$year, com_13 = com_13,
                                              tabela = tabela, premissas = premissas)
    )
  # Grupo da RB4 com a renda média mais próxima (razão em log), mesma carga.
  rb4 <- simples_folhas(distribution_bins, income_components, "RB4", effective_tax) |>
    dplyr::filter(.data$geo_code == "BR", .data$contributors > 0, .data$rank_sum > 0) |>
    simples_carga(premissas, renda = "rank_sum") |>
    dplyr::mutate(renda_media = .data$rank_sum / .data$contributors)
  par <- purrr::map_dfr(seq_len(nrow(grupos)), function(i) {
    r <- rb4[rb4$year == grupos$year[[i]], , drop = FALSE]
    j <- which.min(abs(log(r$renda_media / grupos$renda_media[[i]])))
    tibble::tibble(rb4_bin_code = r$bin_code[[j]], rb4_share_upper = r$share_upper[[j]],
                   rb4_aliq_pf = r$aliq_pf[[j]], rb4_aliq_total = r$aliq_total[[j]])
  })
  dplyr::bind_cols(grupos, par) |>
    dplyr::select("year", "bin_code", "grupo", "ordem", "contributors", "renda_media_real", "simples_medio_real",
                  "simples_share_renda", "pj_share_renda", "dividendos_share_renda",
                  "aliq_pf", "aliq_pf_simples", "aliq_total", "aliq_assalariado",
                  "rb4_bin_code", "rb4_share_upper", "rb4_aliq_pf", "rb4_aliq_total") |>
    dplyr::arrange(.data$year, .data$ordem)
}

# ---------------------------------------------------------------------------
# Textos com número (o JavaScript só exibe)
# ---------------------------------------------------------------------------

pct_ptbr <- function(x, casas = 1) {
  ifelse(is.finite(x), paste0(formatC(100 * x, format = "f", digits = casas, decimal.mark = ","), "%"), NA_character_)
}

milhar_ptbr <- function(x) {
  ifelse(is.finite(x), formatC(round(x), format = "d", big.mark = ".", decimal.mark = ","), NA_character_)
}

# Frase de leitura de cada geografia e ano, comparando com o primeiro ano.
simples_frases_geo <- function(grupos_rb4) {
  p90 <- grupos_rb4[grupos_rb4$grupo == "P90-99", , drop = FALSE]
  primeiro <- min(p90$year)
  base <- p90[p90$year == primeiro, c("geo_code", "simples_share", "pj_share")]
  names(base)[2:3] <- c("simples_base", "pj_base")
  dplyr::left_join(p90, base, by = "geo_code") |>
    dplyr::transmute(
      .data$year, .data$geo_code,
      frase = ifelse(
        .data$year == primeiro,
        sprintf("Em %d, os rendimentos do Simples foram %s da renda dos centis 90 a 99, e os rendimentos de pessoa jurídica, %s.",
                .data$year, pct_ptbr(.data$simples_share), pct_ptbr(.data$pj_share)),
        sprintf("Em %d, os rendimentos do Simples foram %s da renda dos centis 90 a 99 (%s em %d); os rendimentos de pessoa jurídica foram %s (%s em %d).",
                .data$year, pct_ptbr(.data$simples_share), pct_ptbr(.data$simples_base), primeiro,
                pct_ptbr(.data$pj_share), pct_ptbr(.data$pj_base), primeiro)
      )
    )
}

# Síntese nacional por ano: recebedores, concentração e carga do top 0,1% da
# RB9, com o salário de mesma carga.
simples_resumo_nacional <- function(recebedores, grupos_rb9, com_13 = TRUE) {
  br <- recebedores[recebedores$geo_code == "BR", , drop = FALSE]
  topo <- grupos_rb9[grupos_rb9$bin_code == 110, c("year", "contributors", "renda_media_real", "aliq_pf", "aliq_total", "aliq_assalariado"), drop = FALSE]
  names(topo) <- c("year", "topo_declaracoes", "topo_renda_media_real", "topo_aliq_pf", "topo_aliq_total", "topo_aliq_assalariado")
  r <- dplyr::left_join(br, topo, by = "year")
  r$salario_equivalente <- vapply(seq_len(nrow(r)), function(i) {
    salario_equivalente(r$topo_aliq_total[[i]], r$year[[i]], com_13 = com_13)
  }, numeric(1))
  r$frase_recebedores <- sprintf(
    "Em %d, entre %s e %s declarações informaram rendimentos do Simples; a estimativa central é %s, ou %s das declarações.",
    r$year, milhar_ptbr(r$recebedores_min), milhar_ptbr(r$recebedores_max), milhar_ptbr(r$recebedores), pct_ptbr(r$recebedores_share)
  )
  r$frase_carga <- ifelse(
    is.finite(r$salario_equivalente),
    sprintf("Em %d, o top 0,1%% da ordenação pelo Simples (%s declarações, renda média de %s em R$ de 2024) pagou %s da renda em IRPF e %s com o IRPJ e a CSLL atribuídos ao lucro distribuído. É a carga de um assalariado com salário de cerca de %s por mês naquele ano; com a mesma renda, um assalariado pagaria %s.",
            r$year, milhar_ptbr(r$topo_declaracoes), rotulo_dinheiro_ptbr()(r$topo_renda_media_real),
            pct_ptbr(r$topo_aliq_pf), pct_ptbr(r$topo_aliq_total), paste0("R$ ", milhar_ptbr(round(r$salario_equivalente, -2))),
            pct_ptbr(r$topo_aliq_assalariado)),
    NA_character_
  )
  milhar_arredondado <- function(x) ifelse(x >= 1e4, paste0(milhar_ptbr(round(x / 1e3)), " mil"), milhar_ptbr(round(x, -2)))
  r$frase_concentracao <- ifelse(
    is.finite(r$acima_alto) & is.finite(r$acima_milhao),
    sprintf("Cerca de %s declarações tinham mais de R$ 234 mil de 2022 por ano em rendimentos do Simples e reuniam %s do total; cerca de %s passavam de R$ 1 milhão de 2024 e reuniam %s.",
            milhar_arredondado(r$acima_alto), pct_ptbr(r$acima_alto_share, 0), milhar_arredondado(r$acima_milhao),
            pct_ptbr(r$acima_milhao_share, 0)),
    NA_character_
  )
  r
}

# ---------------------------------------------------------------------------
# Saída das páginas Explorar
# ---------------------------------------------------------------------------

write_simples_site_data <- function(distribution_bins, income_components, effective_tax = NULL,
                                    destino = project_path("explorar", "dados")) {
  premissas <- simples_premissas()
  com_13 <- simples_tem_exclusivo(effective_tax)
  centis <- simples_por_centil(distribution_bins, income_components)
  grupos <- simples_grupos_rb4(distribution_bins, income_components)
  receb <- simples_recebedores(distribution_bins, premissas)
  rb9 <- simples_grupos_rb9(distribution_bins, income_components, effective_tax, premissas)
  frases <- simples_frases_geo(grupos)
  resumo <- simples_resumo_nacional(receb, rb9, com_13 = com_13)
  geografias <- read_schema("geographies")
  caminhos <- character()
  escrever <- function(objeto, ...) {
    caminhos <<- c(caminhos, escrever_json_site(objeto, fs::path(destino, ...)))
  }
  for (geo in sort(unique(centis$geo_code))) {
    escrever(list(
      schema_version = versao_esquema_site,
      centis = colunar(centis[centis$geo_code == geo, c("year", "bin_code", "share_upper", "simples_share", "pj_share", "dividendos_share")]),
      grupos = colunar(grupos[grupos$geo_code == geo, setdiff(names(grupos), "geo_code")]),
      recebedores = colunar(receb[receb$geo_code == geo, setdiff(names(receb), "geo_code")]),
      frases = colunar(frases[frases$geo_code == geo, c("year", "frase")])
    ), "simples", paste0(geo, ".json"))
  }
  ufs <- grupos[grupos$grupo == "P90-99" & grupos$geo_code != "BR", c("year", "geo_code", "simples_share", "pj_share")] |>
    dplyr::left_join(receb[, c("year", "geo_code", "recebedores_share")], by = c("year", "geo_code")) |>
    dplyr::left_join(geografias[, c("geo_code", "geo_name")], by = "geo_code")
  escrever(list(
    schema_version = versao_esquema_site,
    inclui_imposto_exclusivo = com_13,
    premissas = list(
      irpj_csll_simples = premissas$irpj_csll_simples,
      irpj_csll_dividendos = premissas$irpj_csll_dividendos,
      limiar_simples_alto = premissas$limiar_simples_alto,
      limiar_simples_milhao = premissas$limiar_simples_milhao
    ),
    resumo = colunar(resumo[, c("year", "declarantes", "recebedores_min", "recebedores", "recebedores_max",
                                "recebedores_share", "simples_total_real", "simples_medio_real", "acima_alto",
                                "acima_alto_share", "acima_milhao", "acima_milhao_share", "salario_equivalente",
                                "frase_recebedores", "frase_concentracao", "frase_carga")]),
    grupos_rb9 = colunar(rb9),
    ufs = colunar(ufs)
  ), "simples-brasil.json")
  unname(caminhos)
}
