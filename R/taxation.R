# Alíquota efetiva média por grupo da distribuição.
#
# A medida principal segue o método do estudo SPE/SPF do Ministério da Fazenda
# sobre o PL 1.087/2025 (`fazenda_spe2025`, seção 2.1, p. 10, e seção 3.1,
# p. 15): imposto devido no ajuste anual mais o imposto estimado sobre os
# rendimentos de tributação exclusiva ou definitiva, dividido pela renda bruta
# estimada (renda do conceito acrescida desse imposto). As tabelas de centis
# trazem os rendimentos exclusivos líquidos e não trazem o imposto retido sobre
# eles; sem essa estimativa, a renda exclusiva entra no denominador sem o
# imposto correspondente no numerador e a alíquota do topo fica subestimada
# (0,9% contra 5,7% no 0,01% de 2024, por exemplo).
#
# Três medidas por grupo:
#   - effective_rate: método da Fazenda (principal);
#   - effective_rate_corporate: acrescenta IRPJ/CSLL atribuídos aos dividendos
#     (camada secundária, premissa de alíquota efetiva média sobre o lucro);
#   - rate_adjustment_only: só o imposto devido no ajuste sobre a renda do
#     conceito, a medida publicada até a versão 0.3 — mantida como decomposição.
#
# As premissas por componente estão em config/schema/tax-assumptions.csv e a
# tabela da PLR em config/schema/plr-table.csv. Anos atípicos (2023, Lei
# 14.754/2023) têm componentes trocados só para esta medida, conforme
# config/schema/tax-year-adjustments.csv.

# Conceitos de renda que contêm os rendimentos exclusivos (e, portanto, onde
# somar o imposto sobre eles ao numerador é coerente com o denominador). Em
# RB1 e nos conceitos estreitos a medida principal fica NA.
rankings_with_exclusive_income <- c("RB2", "RB3", "RB4")

read_tax_assumptions <- function() read_schema("tax-assumptions")

read_plr_table <- function() read_schema("plr-table")

read_tax_year_adjustments <- function() read_schema("tax-year-adjustments")

# Anos atípicos (hoje, só 2023): componentes cujo valor declarado não é fluxo
# recorrente são trocados, só para a alíquota efetiva, pelo valor do ano de
# referência no mesmo grupo, corrigido pela variação dos demais rendimentos
# exclusivos e isentos do grupo. Devolve os componentes ajustados e a diferença
# de renda por grupo (`income_adjustment`), que corrige a RB4 do denominador.
# Procedimento do relatório da SPE de 2025 (`fazenda_relatorio2025`, p. 5–6).
adjust_atypical_years <- function(income_components, adjustments = read_tax_year_adjustments(),
                                  fields = read_schema("fields")) {
  chaves <- c("year", "geo_level", "geo_code", "ranking_id", "bin_code")
  vazio <- income_components[0, chaves]
  vazio$income_adjustment <- numeric()
  if (nrow(adjustments) == 0L) return(list(income_components = income_components, income_adjustment = vazio))
  grupos_base <- fields$field_id[fields$group %in% c("exclusive", "exempt")]

  ajustes <- purrr::map(split(adjustments, adjustments$year), function(aj) {
    ano <- aj$year[[1]]
    ref <- aj$reference_year[[1]]
    alvo <- aj$component_id
    base <- setdiff(grupos_base, alvo)
    somas <- income_components |>
      dplyr::filter(.data$year %in% c(ano, ref), .data$component_id %in% c(base, alvo)) |>
      dplyr::group_by(dplyr::across(dplyr::all_of(chaves)), .data$component_id) |>
      dplyr::summarise(v = sum(.data$value_nominal, na.rm = TRUE), .groups = "drop")
    if (!any(somas$year == ano) || !any(somas$year == ref)) return(NULL)
    demais <- somas |>
      dplyr::filter(.data$component_id %in% base) |>
      dplyr::group_by(dplyr::across(dplyr::all_of(chaves))) |>
      dplyr::summarise(d = sum(.data$v), .groups = "drop") |>
      dplyr::mutate(periodo = ifelse(.data$year == ano, "atual", "ref")) |>
      dplyr::select(-"year") |>
      tidyr::pivot_wider(names_from = "periodo", values_from = "d")
    # Fator do grupo; onde a base do grupo é nula, o fator da distribuição.
    demais <- demais |>
      dplyr::group_by(.data$geo_level, .data$geo_code, .data$ranking_id) |>
      dplyr::mutate(
        fator_geral = sum(.data$atual, na.rm = TRUE) / sum(.data$ref, na.rm = TRUE),
        fator = dplyr::if_else(
          is.finite(.data$atual / .data$ref) & .data$ref > 0, .data$atual / .data$ref, .data$fator_geral
        )
      ) |>
      dplyr::ungroup()
    novos <- somas |>
      dplyr::filter(.data$year == ref, .data$component_id %in% alvo) |>
      dplyr::select(-"year") |>
      dplyr::inner_join(dplyr::select(demais, -"atual", -"ref", -"fator_geral"),
                        by = setdiff(chaves, "year")) |>
      dplyr::transmute(dplyr::across(dplyr::all_of(setdiff(chaves, "year"))), .data$component_id,
                       year = ano, novo = .data$v * .data$fator)
    novos
  })
  novos <- dplyr::bind_rows(ajustes)
  if (nrow(novos) == 0L) return(list(income_components = income_components, income_adjustment = vazio))

  chave_comp <- c(chaves, "component_id")
  ajustados <- income_components |>
    dplyr::left_join(novos, by = chave_comp) |>
    dplyr::mutate(
      diferenca = dplyr::if_else(is.na(.data$novo), 0, .data$novo - dplyr::coalesce(.data$value_nominal, 0)),
      value_nominal = dplyr::if_else(is.na(.data$novo), .data$value_nominal, .data$novo)
    )
  diferencas <- ajustados |>
    dplyr::group_by(dplyr::across(dplyr::all_of(chaves))) |>
    dplyr::summarise(income_adjustment = sum(.data$diferenca), .groups = "drop") |>
    dplyr::filter(.data$income_adjustment != 0)
  list(
    income_components = dplyr::select(ajustados, -"novo", -"diferenca"),
    income_adjustment = diferencas
  )
}

# Imposto da tabela exclusiva da PLR sobre um valor anual por beneficiário.
plr_tax_per_recipient <- function(amount, year, plr_table) {
  valor <- pmax(dplyr::coalesce(as.numeric(amount), 0), 0)
  valor[!is.finite(valor)] <- 0
  imposto <- numeric(length(valor))
  for (ano in unique(year)) {
    faixas <- plr_table[plr_table$year_min <= ano & plr_table$year_max >= ano, , drop = FALSE]
    if (nrow(faixas) == 0L) {
      rlang::abort(paste0("Tabela da PLR sem faixas para ", ano, " em config/schema/plr-table.csv."))
    }
    faixas <- faixas[order(faixas$lower), , drop = FALSE]
    superior <- c(faixas$lower[-1L], Inf)
    i <- which(year == ano)
    imposto[i] <- Reduce(`+`, lapply(seq_len(nrow(faixas)), function(k) {
      pmax(0, pmin(valor[i], superior[k]) - faixas$lower[k]) * faixas$rate[k]
    }))
  }
  imposto
}

# Imposto estimado por grupo folha: `tax_exclusive_est` (camada exclusiva) e
# `tax_corporate_est` (camada corporativa), com os valores do ajuste anual.
estimate_bin_taxes <- function(distribution_bins, income_components,
                               assumptions = read_tax_assumptions(),
                               plr_table = read_plr_table()) {
  chaves <- c("year", "geo_level", "geo_code", "ranking_id", "bin_code")
  necessarios <- unique(c("tax_due", "tax_base", assumptions$component_id))
  largos <- income_components |>
    dplyr::filter(.data$component_id %in% necessarios) |>
    dplyr::select(dplyr::all_of(chaves), "component_id", "value_nominal") |>
    tidyr::pivot_wider(names_from = "component_id", values_from = "value_nominal", values_fn = sum)
  for (coluna in setdiff(necessarios, names(largos))) largos[[coluna]] <- NA_real_

  base <- leaf_distribution(distribution_bins) |>
    dplyr::select(dplyr::all_of(chaves), "share_lower", "share_upper", "contributors", "rank_sum") |>
    dplyr::inner_join(largos, by = chaves)

  zero <- function(x) dplyr::coalesce(as.numeric(x), 0)
  # Alíquota média do ajuste no grupo; fora de [0, 1) não serve para o
  # gross-up do 13º e o grupo fica sem imposto estimado sobre ele.
  t_ajuste <- dplyr::if_else(
    zero(base$tax_base) > 0 & zero(base$tax_due) >= 0 & zero(base$tax_due) < zero(base$tax_base),
    zero(base$tax_due) / zero(base$tax_base),
    0
  )

  imposto_componente <- function(linha) {
    x <- pmax(zero(base[[linha$component_id]]), 0)
    switch(linha$method,
      group_rate_grossup = x * t_ajuste / (1 - t_ajuste),
      flat_grossup = x * linha$rate / (1 - linha$rate),
      plr_table = {
        beneficiarios <- zero(base$contributors) * linha$rate
        por_beneficiario <- dplyr::if_else(beneficiarios > 0, x / beneficiarios, 0)
        beneficiarios * plr_tax_per_recipient(por_beneficiario, base$year, plr_table)
      },
      none = rep(0, nrow(base)),
      rlang::abort(paste0("Método de estimativa desconhecido em tax-assumptions.csv: ", linha$method))
    )
  }
  soma_camada <- function(camada) {
    linhas <- assumptions[assumptions$layer == camada, , drop = FALSE]
    if (nrow(linhas) == 0L) return(rep(0, nrow(base)))
    Reduce(`+`, lapply(seq_len(nrow(linhas)), function(i) imposto_componente(linhas[i, ])))
  }
  base$tax_exclusive_est <- soma_camada("exclusive")
  base$tax_corporate_est <- soma_camada("corporate")
  base
}

effective_tax_rates <- function(distribution_bins, income_components,
                                assumptions = read_tax_assumptions(),
                                plr_table = read_plr_table(),
                                year_adjustments = read_tax_year_adjustments()) {
  razao <- function(imposto, renda) {
    dplyr::if_else(
      is.finite(renda) & renda > 0 & is.finite(imposto) & imposto >= 0 & imposto <= renda,
      imposto / renda,
      NA_real_
    )
  }
  atipicos <- adjust_atypical_years(income_components, year_adjustments)
  estimate_bin_taxes(distribution_bins, atipicos$income_components, assumptions, plr_table) |>
    dplyr::left_join(atipicos$income_adjustment, by = c("year", "geo_level", "geo_code", "ranking_id", "bin_code")) |>
    dplyr::mutate(
      income_adjustment = dplyr::coalesce(.data$income_adjustment, 0),
      tax_due = as.numeric(.data$tax_due),
      contem_exclusivos = .data$ranking_id %in% rankings_with_exclusive_income,
      tax_total = .data$tax_due + .data$tax_exclusive_est,
      income_gross = .data$rank_sum + .data$income_adjustment + .data$tax_exclusive_est,
      tax_total_corporate = .data$tax_total + .data$tax_corporate_est,
      income_gross_corporate = .data$income_gross + .data$tax_corporate_est,
      effective_rate = dplyr::if_else(
        .data$contem_exclusivos, razao(.data$tax_total, .data$income_gross), NA_real_
      ),
      effective_rate_corporate = dplyr::if_else(
        .data$contem_exclusivos,
        razao(.data$tax_total_corporate, .data$income_gross_corporate),
        NA_real_
      ),
      # A razão só é interpretável quando o conceito de renda do ranking contém
      # a renda que foi tributada. Nos conceitos estreitos (RB5, RB9, RB10) um
      # grupo pode ter renda do conceito próxima de zero e ainda dever imposto
      # sobre rendimentos que ficam de fora dele — a divisão então produz
      # "alíquotas" de milhares por cento, que não medem carga tributária
      # nenhuma. `tax_due > rank_sum` é sinal suficiente de que o conceito não
      # cobre a base tributada; nesses casos a razão fica NA. Os valores de
      # `tax_due` e `rank_sum` permanecem na tabela, sem substituição.
      rate_adjustment_only = razao(.data$tax_due, .data$rank_sum)
    ) |>
    dplyr::select(
      "year", "geo_level", "geo_code", "ranking_id", "bin_code",
      "share_lower", "share_upper", "contributors", "rank_sum",
      "tax_due", "income_adjustment", "tax_exclusive_est", "tax_corporate_est",
      "tax_total", "income_gross", "tax_total_corporate", "income_gross_corporate",
      "effective_rate", "effective_rate_corporate", "rate_adjustment_only"
    )
}

effective_tax_measures <- c("effective_rate", "effective_rate_corporate", "rate_adjustment_only")

# Grupos agregados: razão de somas dentro de cada grupo. `top_0_7` existe para
# conferência com o estudo da Fazenda, que cita a alíquota "a partir dos 0,7%
# declarantes mais ricos".
effective_tax_summary <- function(effective_tax) {
  thresholds <- c(all = 0, top_10 = 0.90, top_1 = 0.99, top_0_7 = 0.993, top_0_1 = 0.999, top_0_01 = 0.9999)
  razao <- function(imposto, renda) dplyr::if_else(renda > 0 & imposto >= 0 & imposto <= renda, imposto / renda, NA_real_)
  purrr::map_dfr(names(thresholds), function(group) {
    cutoff <- thresholds[[group]]
    effective_tax |>
      dplyr::filter(.data$share_lower >= cutoff - share_tolerance) |>
      dplyr::group_by(.data$year, .data$geo_level, .data$geo_code, .data$ranking_id) |>
      dplyr::summarise(
        contem_exclusivos = all(.data$ranking_id %in% rankings_with_exclusive_income),
        tax_due = sum(.data$tax_due, na.rm = TRUE),
        income = sum(.data$rank_sum, na.rm = TRUE),
        tax_total = sum(.data$tax_total, na.rm = TRUE),
        income_gross = sum(.data$income_gross, na.rm = TRUE),
        tax_total_corporate = sum(.data$tax_total_corporate, na.rm = TRUE),
        income_gross_corporate = sum(.data$income_gross_corporate, na.rm = TRUE),
        .groups = "drop"
      ) |>
      dplyr::mutate(
        group = group,
        effective_rate = dplyr::if_else(.data$contem_exclusivos, razao(.data$tax_total, .data$income_gross), NA_real_),
        effective_rate_corporate = dplyr::if_else(
          .data$contem_exclusivos, razao(.data$tax_total_corporate, .data$income_gross_corporate), NA_real_
        ),
        rate_adjustment_only = razao(.data$tax_due, .data$income)
      ) |>
      dplyr::select(-"contem_exclusivos")
  })
}
