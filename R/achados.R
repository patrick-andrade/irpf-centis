# Dados dos achados da página inicial (explorar/dados/achados.json).
#
# A composição da renda por centil não cabia nos JSON das páginas Explorar, que
# trazem só a soma nacional de cada componente. A página inicial mostra que, no
# topo, a maior parte da renda é isenta: precisa da parcela de cada tipo de
# rendimento em cada grupo.

# Quatro tipos, na ordem do empilhamento do gráfico (de baixo para cima). Lucros
# e dividendos saem dos isentos porque são o achado; heranças e doações
# (component_group "transfer") ficam fora, como no conceito RB4.
tipos_renda_achados <- c("tributavel", "exclusiva", "outros_isentos", "dividendos")

tipo_renda_achado <- function(component_id, component_group) {
  dplyr::case_when(
    component_id == "dividends" ~ "dividendos",
    component_group == "taxable" ~ "tributavel",
    component_group == "exclusive" ~ "exclusiva",
    component_group == "exempt" ~ "outros_isentos",
    TRUE ~ NA_character_
  )
}

# Limite superior de cada grupo disjunto: centis 1 a 99, nove décimos do top 1%
# (101 a 109) e dez centésimos do top 0,1% (111 a 120).
limite_superior_grupo <- function(bin_code) {
  dplyr::case_when(
    bin_code <= 99 ~ bin_code / 100,
    bin_code <= 109 ~ 0.99 + (bin_code - 100) / 1000,
    TRUE ~ 0.999 + (bin_code - 110) / 10000
  )
}

composicao_por_grupo <- function(income_components, geo = "BR", ranking = "RB4") {
  base <- income_components |>
    dplyr::filter(
      .data$geo_code == geo,
      .data$ranking_id == ranking,
      .data$bin_code %in% c(1:99, 101:109, 111:120)
    ) |>
    dplyr::mutate(tipo = tipo_renda_achado(.data$component_id, .data$component_group)) |>
    dplyr::filter(!is.na(.data$tipo)) |>
    dplyr::group_by(.data$year, .data$bin_code, .data$tipo) |>
    # Ausência preservada: um tipo sem nenhum valor conhecido fica NA, não 0.
    dplyr::summarise(valor = sum_known_values(.data$value_real), .groups = "drop")

  # Um tipo ausente (NA, ou sem linha no grupo) torna a composição do grupo
  # incompleta: normalizar pelos outros tipos publicaria parcelas erradas que
  # parecem completas. O grupo incompleto sai com as quatro parcelas NA.
  largo <- tidyr::pivot_wider(base, names_from = "tipo", values_from = "valor")
  for (tipo in setdiff(tipos_renda_achados, names(largo))) largo[[tipo]] <- NA_real_
  valores <- as.matrix(largo[, tipos_renda_achados])
  completo <- stats::complete.cases(valores)
  total <- rowSums(valores)
  # Grupos sem renda declarada no conceito (os primeiros centis) não têm
  # composição: a parcela seria 0/0.
  manter <- !completo | total > 0
  largo <- largo[manter, , drop = FALSE]
  valores <- valores[manter, , drop = FALSE]
  parcelas <- valores / rowSums(valores)
  parcelas[!stats::complete.cases(valores), ] <- NA_real_
  largo[, tipos_renda_achados] <- as.data.frame(parcelas)
  largo$share_upper <- limite_superior_grupo(largo$bin_code)
  largo <- largo[order(largo$year, largo$bin_code), c("year", "bin_code", "share_upper", tipos_renda_achados)]
  tibble::as_tibble(largo)
}

write_site_achados <- function(income_components, destino = project_path("explorar", "dados")) {
  escrever_json_site(
    list(
      schema_version = versao_esquema_site,
      composicao = colunar(composicao_por_grupo(income_components))
    ),
    fs::path(destino, "achados.json")
  )
}
