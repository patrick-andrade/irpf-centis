synthetic_tax_components <- function(bins, values = list(tax_due = function(leafs) 0.2 * leafs$rank_sum)) {
  leafs <- leaf_distribution(bins)
  purrr::imap_dfr(values, function(f, id) {
    tibble::tibble(
      year = leafs$year, geo_level = leafs$geo_level, geo_code = leafs$geo_code,
      ranking_id = leafs$ranking_id, bin_code = leafs$bin_code,
      component_id = id, component_group = "tax",
      field_label = id, unit = "BRL",
      value_nominal = f(leafs),
      source_id = "synthetic", source_file = "fixture.xlsx", source_sheet = "BRIV"
    )
  })
}

# Premissas e tabela da PLR mínimas, independentes dos CSV do projeto, para que
# os testes unitários fixem a aritmética e não os parâmetros.
premissas_teste <- function() {
  base <- tibble::tribble(
    ~component_id, ~layer, ~method, ~rate,
    "thirteenth_salary", "exclusive", "group_rate_grossup", NA_real_,
    "financial_income", "exclusive", "flat_grossup", 0.15,
    "profit_sharing", "exclusive", "plr_table", 0.125,
    "accumulated_income", "exclusive", "none", NA_real_,
    "dividends", "corporate", "flat_grossup", 0.17
  )
  base
}

plr_teste <- tibble::tribble(
  ~year_min, ~year_max, ~lower, ~rate,
  2000, 2100, 0, 0,
  2000, 2100, 1000, 0.1,
  2000, 2100, 2000, 0.2
)

test_that("sem rendimentos exclusivos, as três medidas coincidem com imposto sobre renda", {
  bins <- synthetic_distribution()
  components <- synthetic_tax_components(bins)
  rates <- effective_tax_rates(bins, components, premissas_teste(), plr_teste)
  expect_equal(nrow(rates), 118L)
  expect_equal(unique(round(rates$effective_rate, 12)), 0.2)
  expect_equal(unique(round(rates$rate_adjustment_only, 12)), 0.2)
  expect_equal(unique(round(rates$effective_rate_corporate, 12)), 0.2)
  zero_income <- bins |>
    dplyr::mutate(rank_sum = ifelse(.data$bin_code == 1L, 0, .data$rank_sum))
  zero_rates <- effective_tax_rates(zero_income, components, premissas_teste(), plr_teste)
  expect_true(is.na(zero_rates$effective_rate[zero_rates$bin_code == 1L]))
  expect_true(is.na(zero_rates$rate_adjustment_only[zero_rates$bin_code == 1L]))
})

test_that("imposto exclusivo segue o método da Fazenda componente a componente", {
  bins <- synthetic_distribution() # grupos folha com renda 100 e 100 declarantes na base
  components <- synthetic_tax_components(bins, list(
    tax_due = function(l) rep(10, nrow(l)),
    tax_base = function(l) rep(50, nrow(l)), # alíquota do ajuste t = 0,2
    thirteenth_salary = function(l) rep(8, nrow(l)),
    financial_income = function(l) rep(17, nrow(l)),
    profit_sharing = function(l) 1500 * l$contributors * 0.125, # 1.500 por beneficiário
    accumulated_income = function(l) rep(5, nrow(l)),
    dividends = function(l) rep(83, nrow(l))
  ))
  rates <- effective_tax_rates(bins, components, premissas_teste(), plr_teste)
  g <- rates[rates$bin_code == 50L, ]
  beneficiarios <- 100 * 0.125
  plr <- beneficiarios * (1500 - 1000) * 0.1
  esperado <- 8 * 0.2 / 0.8 + 17 * 0.15 / 0.85 + plr + 0
  expect_equal(g$tax_exclusive_est, esperado)
  expect_equal(g$tax_corporate_est, 83 * 0.17 / 0.83)
  expect_equal(g$tax_total, 10 + esperado)
  expect_equal(g$income_gross, 100 + esperado)
  expect_equal(g$effective_rate, (10 + esperado) / (100 + esperado))
  expect_equal(g$effective_rate_corporate, (10 + esperado + 17) / (100 + esperado + 17))
  expect_equal(g$rate_adjustment_only, 10 / 100)
})

test_that("tabela da PLR é progressiva por faixa e falha sem faixas do ano", {
  expect_equal(plr_tax_per_recipient(c(500, 1500, 3000, NA), rep(2024, 4), plr_teste),
               c(0, 50, 100 + 200, 0))
  expect_error(plr_tax_per_recipient(1, 1990, plr_teste), "sem faixas")
})

test_that("medida principal fica NA em conceitos que não contêm a renda exclusiva", {
  bins <- synthetic_distribution(ranking_id = "RTB")
  components <- synthetic_tax_components(bins)
  rates <- effective_tax_rates(bins, components, premissas_teste(), plr_teste)
  expect_true(all(is.na(rates$effective_rate)))
  expect_true(all(is.na(rates$effective_rate_corporate)))
  expect_equal(unique(round(rates$rate_adjustment_only, 12)), 0.2)
})

test_that("resumo por grupos agrega topo e total coerentemente", {
  bins <- synthetic_distribution()
  components <- synthetic_tax_components(bins, list(
    tax_due = function(l) ifelse(l$bin_code >= 101L, 0.1, 0.2) * l$rank_sum
  ))
  rates <- effective_tax_rates(bins, components, premissas_teste(), plr_teste)
  summary <- effective_tax_summary(rates)
  expect_setequal(unique(summary$group), c("all", "top_10", "top_1", "top_0_7", "top_0_1", "top_0_01"))
  top1 <- summary[summary$group == "top_1", ]
  top_income <- sum(rates$rank_sum[rates$share_lower >= 0.99 - 1e-9])
  top_tax <- sum(rates$tax_due[rates$share_lower >= 0.99 - 1e-9])
  expect_equal(top1$rate_adjustment_only, top_tax / top_income)
  expect_equal(top1$effective_rate, 0.1, tolerance = 1e-12)
  all_rate <- summary[summary$group == "all", ]
  expect_lt(top1$effective_rate, all_rate$effective_rate)
})

# Conferência com a fonte: o estudo SPE/SPF da Fazenda sobre o PL 1.087/2025
# (p. 15) relata, para 2022, alíquota crescente até o centésimo 94, onde
# atinge 12%, 8,54% "a partir dos 0,7% declarantes mais ricos" e 5,67% no
# 0,01% mais rico. A fixture traz os grupos folha de 2022, Brasil, RB4, da
# tabela pública de centis da Receita; as premissas e a tabela da PLR são as
# do projeto. O 8,54% é lido na Figura 4 em escala de centésimos, e nossa
# melhor correspondência é o grupo 104 (p99,3–99,4), daí a tolerância maior.
aliquotas_fixture_fazenda <- function() {
  fixture <- readr::read_csv(test_path("..", "fixtures", "centis-2022-2023-br-rb4-aliquota.csv"), show_col_types = FALSE)
  fixture$year <- as.integer(fixture$year)
  identificacao <- c("year", "bin_code", "share_lower", "share_upper", "contributors", "rank_sum")
  bins <- fixture[, identificacao] |>
    dplyr::mutate(geo_level = "national", geo_code = "BR", ranking_id = "RB4", is_leaf = TRUE)
  components <- fixture |>
    tidyr::pivot_longer(-dplyr::all_of(identificacao), names_to = "component_id", values_to = "value_nominal") |>
    dplyr::select("year", "bin_code", "component_id", "value_nominal") |>
    dplyr::mutate(geo_level = "national", geo_code = "BR", ranking_id = "RB4")
  effective_tax_rates(bins, components, read_tax_assumptions(), read_plr_table(), read_tax_year_adjustments())
}

test_that("método reproduz as alíquotas publicadas pela Fazenda para 2022", {
  rates <- aliquotas_fixture_fazenda()
  rates <- rates[rates$year == 2022L, ]
  expect_true(all(rates$income_adjustment == 0))

  pico <- rates[which.max(rates$effective_rate), ]
  expect_equal(pico$bin_code, 94L)
  expect_equal(pico$effective_rate, 0.12, tolerance = 0.003 / 0.12)
  expect_equal(rates$effective_rate[rates$bin_code == 104L], 0.0854, tolerance = 0.003 / 0.0854)
  expect_equal(rates$effective_rate[rates$bin_code == 120L], 0.0567, tolerance = 0.0005 / 0.0567)
})

# Em 2023, a Lei 14.754/2023 levou ganhos de vários anos para "aplicações
# financeiras" e "outros" exclusivos. O relatório da SPE de 2025 (p. 5–6) troca
# essas colunas pelos valores de 2022 corrigidos e publica (p. 9): pico de 12,0%
# no centésimo 93 e 4,6% no 0,01% mais rico, "quase a mesma alíquota" do centil
# 63. Sem o ajuste, a premissa de 15% leva o 0,01% a 9,3%.
test_that("ajuste de 2023 reproduz o relatório da SPE de 2025", {
  rates <- aliquotas_fixture_fazenda()
  rates <- rates[rates$year == 2023L, ]
  expect_true(any(rates$income_adjustment != 0))

  pico <- rates[which.max(rates$effective_rate), ]
  expect_equal(pico$bin_code, 93L)
  expect_equal(pico$effective_rate, 0.12, tolerance = 0.003 / 0.12)
  expect_equal(rates$effective_rate[rates$bin_code == 120L], 0.046, tolerance = 0.001 / 0.046)
  expect_equal(rates$effective_rate[rates$bin_code == 63L], 0.046, tolerance = 0.002 / 0.046)
  # A medida só do ajuste não passa pela troca.
  expect_equal(rates$rate_adjustment_only, rates$tax_due / rates$rank_sum)
})

test_that("ajuste de ano atípico troca o componente pelo do ano de referência corrigido", {
  base <- function(ano, fin, outros_isentos) {
    tibble::tibble(
      year = ano, geo_level = "national", geo_code = "BR", ranking_id = "RB4", bin_code = 1L,
      component_id = c("financial_income", "dividends"), value_nominal = c(fin, outros_isentos)
    )
  }
  comp <- dplyr::bind_rows(base(2022L, 10, 100), base(2023L, 500, 120))
  aj <- tibble::tibble(year = 2023L, component_id = "financial_income", reference_year = 2022L)
  campos <- tibble::tibble(field_id = c("financial_income", "dividends"), group = c("exclusive", "exempt"))
  r <- adjust_atypical_years(comp, aj, campos)
  novo <- r$income_components$value_nominal[r$income_components$year == 2023L &
                                              r$income_components$component_id == "financial_income"]
  expect_equal(novo, 10 * 120 / 100)
  expect_equal(r$income_adjustment$income_adjustment, 12 - 500)
  # Ano de referência e outros componentes ficam intactos.
  expect_equal(r$income_components$value_nominal[r$income_components$year == 2022L], c(10, 100))
})
