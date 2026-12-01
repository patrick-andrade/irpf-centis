# Formatação numérica em português: milhar com ponto, decimal com vírgula.
# `scales` usa as convenções do inglês por padrão, o que faria "R$ 154,061"
# ser lido como cento e cinquenta e quatro reais em vez de cento e cinquenta
# e quatro mil.
fmt_brl <- function(x, accuracy = 1) {
  scales::label_currency(
    prefix = "R$ ", accuracy = accuracy,
    big.mark = ".", decimal.mark = ","
  )(x)
}

fmt_count <- function(x) {
  scales::label_number(accuracy = 1, big.mark = ".", decimal.mark = ",")(x)
}

fmt_index <- function(x, accuracy = 0.001) {
  scales::number(x, accuracy = accuracy, big.mark = ".", decimal.mark = ",")
}

fmt_share <- function(x, accuracy = 0.1) {
  scales::percent(x, accuracy = accuracy, big.mark = ".", decimal.mark = ",")
}

read_processed_or_empty <- function(file, type = c("parquet", "csv")) {
  type <- match.arg(type)
  path <- project_path("data/processed", file)
  if (!fs::file_exists(path)) return(tibble::tibble())
  if (type == "parquet") arrow::read_parquet(path) else readr::read_csv(path, show_col_types = FALSE)
}

load_report_data <- function() {
  list(
    bins = read_processed_or_empty("distribution-bins.parquet"),
    components = read_processed_or_empty("income-components.parquet"),
    metrics = read_processed_or_empty("distribution-metrics.parquet"),
    effective_tax = read_processed_or_empty("effective-tax.parquet"),
    decomposition = read_processed_or_empty("theil-decomposition-uf.parquet"),
    wealth = read_processed_or_empty("wealth-ranked-national.parquet"),
    wealth_metrics = read_processed_or_empty("wealth-metrics.parquet"),
    checks = read_processed_or_empty("quality-checks.csv", "csv")
  )
}

report_has_data <- function(data) {
  nrow(data$bins) > 0L && nrow(data$metrics) > 0L
}

data_unavailable_callout <- function() {
  cat("\n::: {.callout-warning}\n## Dados processados ainda não disponíveis\nExecute `run.cmd download`, `run.cmd context` e `run.cmd build`. A publicação externa permanece bloqueada enquanto o checklist não estiver concluído.\n:::\n")
}

latest_metrics_table <- function(metrics, ranking = "RB4") {
  if (nrow(metrics) == 0L) return(tibble::tibble())
  latest <- max(metrics$year, na.rm = TRUE)
  # Nomes por extenso: "AC" e "RO" não são leitura de público geral, e o
  # dicionário de geografias já traz o nome ao lado do código.
  nomes <- read_schema("geographies") |>
    dplyr::select("geo_code", "geo_name")
  metrics |>
    dplyr::filter(.data$year == latest, .data$ranking_id == .env$ranking, .data$geo_level == "state") |>
    dplyr::left_join(nomes, by = "geo_code") |>
    dplyr::mutate(geo_name = dplyr::coalesce(.data$geo_name, .data$geo_code)) |>
    dplyr::select(
      `Unidade da Federação` = "geo_name", Declarantes = "contributors",
      `Renda média (R$ de 2024)` = "income_mean_real", `Gini agrupado` = "gini_grouped",
      `Top 1%` = "top_1_share"
    ) |>
    dplyr::arrange(dplyr::desc(.data$`Gini agrupado`))
}

# Participação no topo com o grupo de tamanho fixo: as `fracao` declarações de
# maior renda do primeiro ano, mantidas em número nos anos seguintes. Isola o
# efeito do crescimento do universo declarante sobre a participação do topo.
# Dentro do grupo de fronteira, interpolação linear (os grupos do topo têm 0,1%
# ou menos das declarações, então o erro é desprezível).
participacao_grupo_fixo <- function(bins, ranking = "RB4", geo = "BR", fracao = 0.01) {
  folhas <- c(1:99, 101:109, 111:120)
  b <- bins[bins$ranking_id == ranking & bins$geo_code == geo & bins$bin_code %in% folhas, , drop = FALSE]
  if (nrow(b) == 0L) return(tibble::tibble())
  anos <- sort(unique(b$year))
  base <- b[b$year == anos[[1]], , drop = FALSE]
  tamanho <- round(fracao * sum(base$contributors))
  topo <- function(d, k) {
    d <- d[order(-d$share_lower), , drop = FALSE]
    acumulado <- cumsum(d$contributors)
    i <- which(acumulado >= k)[[1]]
    cheios <- if (i > 1L) sum(d$rank_sum[seq_len(i - 1L)]) else 0
    faltam <- k - (if (i > 1L) acumulado[[i - 1L]] else 0)
    (cheios + faltam * d$rank_sum[[i]] / d$contributors[[i]]) / sum(d$rank_sum)
  }
  dplyr::bind_rows(lapply(anos, function(ano) {
    d <- b[b$year == ano, , drop = FALSE]
    tibble::tibble(
      year = ano,
      declaracoes = sum(d$contributors),
      tamanho = tamanho,
      publicado = topo(d, round(fracao * sum(d$contributors))),
      fixo = topo(d, tamanho)
    )
  }))
}

executive_findings <- function(metrics, effective_tax = NULL) {
  national <- metrics |>
    dplyr::filter(.data$geo_code == "BR", .data$ranking_id == "RB4") |>
    dplyr::arrange(.data$year)
  if (nrow(national) < 2L) return(character())
  first <- national[1, ]
  last <- national[nrow(national), ]
  # `sprintf("%.3f")` escreve "0.577" mesmo em texto em português; os números
  # passam pelos mesmos formatadores das tabelas. A comparação é feita sobre o
  # valor exibido: se os dois arredondam igual, a frase não pode dizer que mudou.
  trajetoria <- function(a, b, formatar) {
    de <- formatar(a)
    para <- formatar(b)
    if (identical(de, para)) return(paste("manteve-se em", de))
    paste(if (b > a) "aumentou" else "diminuiu", "de", de, "para", para)
  }
  # A ordem segue a dos achados da página inicial: concentração, imposto,
  # desigualdade no conjunto e estados.
  c(
    sprintf("A participação do top 1%% %s entre %d e %d.", trajetoria(first$top_1_share, last$top_1_share, fmt_share), first$year, last$year),
    sprintf("Em %d, o top 0,1%% concentrou %s da RB4 declarada.", last$year, fmt_share(last$top_0_1_share)),
    executive_tax_findings(effective_tax, trajetoria),
    sprintf("O Gini agrupado da RB4 %s no período.", trajetoria(first$gini_grouped, last$gini_grouped, fmt_index)),
    "As diferenças estaduais são relativas às distribuições internas de cada UF; os limites monetários de um mesmo centil variam entre estados."
  )
}

# Alíquota efetiva pelo método da Fazenda, Brasil, RB4: o pico e o 0,01% do
# topo no último ano, e a variação do 0,01% e do centil 50 desde o primeiro.
# Como na página inicial e no relatório da SPE de 2025, os dez primeiros centis
# ficam fora da busca do pico. 2018 não serve de ponto de partida: o grupo do
# 0,01% daquele ano destoa da série.
executive_tax_findings <- function(effective_tax, trajetoria) {
  if (is.null(effective_tax) || nrow(effective_tax) == 0L) return(character())
  br <- effective_tax |>
    dplyr::filter(.data$geo_code == "BR", .data$ranking_id == "RB4", is.finite(.data$effective_rate))
  anos <- sort(unique(br$year))
  if (length(anos) < 2L) return(character())
  ultimo <- max(anos)
  primeiro <- min(setdiff(anos, 2018L))
  taxa <- function(ano, bin) br$effective_rate[br$year == ano & br$bin_code == bin]
  do_ano <- br[br$year == ultimo & br$bin_code > 10L, ]
  pico <- do_ano[which.max(do_ano$effective_rate), ]
  onde <- if (pico$bin_code <= 99L) paste("no centil", pico$bin_code) else "dentro do 1% do topo"
  c(
    sprintf(
      "Em %d, a alíquota efetiva do imposto de renda chegou a %s %s e caiu a %s no 0,01%% de maior renda, cuja renda é sobretudo isenta.",
      ultimo, fmt_share(pico$effective_rate), onde, fmt_share(taxa(ultimo, 120L))
    ),
    sprintf(
      "Entre %d e %d, a alíquota efetiva do 0,01%% de maior renda %s; a do centil 50 %s.",
      primeiro, ultimo,
      trajetoria(taxa(primeiro, 120L), taxa(ultimo, 120L), fmt_share),
      trajetoria(taxa(primeiro, 50L), taxa(ultimo, 50L), fmt_share)
    )
  )
}
