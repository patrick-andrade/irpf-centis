# Portões de plausibilidade dos indicadores derivados. Existem porque a
# alíquota efetiva de 2017-2021 chegou a ser publicada acima de 100%.

metrics_fixture <- function(...) {
  base <- tibble::tibble(
    year = 2017:2024, geo_level = "national", geo_code = "BR", ranking_id = "RB4",
    gini_grouped = seq(0.58, 0.61, length.out = 8),
    atkinson_grouped = 0.25, wolfson_grouped = 0.4, palma = 3.2
  )
  overrides <- list(...)
  for (name in names(overrides)) base[[name]] <- overrides[[name]]
  base
}

tax_fixture <- function(rates) tibble::tibble(effective_rate = rates)

# Endividamento e contagens de topo mínimos e sadios, para os testes que miram
# os outros portões do mesmo conjunto.
wealth_fixture <- function(ratios = c(0.1, 0.25, NA_real_)) {
  tibble::tibble(
    debt_income_ratio = ratios,
    assets_total_real = c(100, 200, 300),
    assets_sum_real = c(100, 200, 300)
  )
}

top_counts_fixture <- function(contributors = c(1000, 100, 10, 1)) {
  tibble::tibble(
    year = 2024L, geo_code = "BR", ranking_id = "RB4",
    group = c("top_10", "top_1", "top_0_1", "top_0_01"),
    share_lower = c(0.9, 0.99, 0.999, 0.9999),
    contributors = contributors
  )
}

faixa_de <- function(checks) checks[checks$check == "effective_rate_range", ]

test_that("alíquota efetiva fora de [0, 1] reprova o portão", {
  ok <- faixa_de(validate_effective_rate_range(tax_fixture(c(0, 0.05, 0.1, NA_real_))))
  expect_equal(ok$status, "pass")

  bad <- faixa_de(validate_effective_rate_range(tax_fixture(c(0.05, 1.23, Inf))))
  expect_equal(bad$status, "fail")
  expect_match(bad$detail, "2 grupo")
  expect_equal(faixa_de(validate_effective_rate_range(tax_fixture(numeric())))$status, "fail")
})

test_that("120 linhas sem os códigos exatos de 1 a 120 reprovam", {
  bins <- tidyr::expand_grid(
    year = 2024L, geo_code = "BR", ranking_id = "RB4", bin_code = 1:120
  )
  expect_equal(validate_bin_counts(bins)$status, "pass")
  for (invalid in list(121, 1.5, Inf, NA_real_, 119L)) {
    candidate <- bins
    candidate$bin_code[[120]] <- invalid
    expect_equal(validate_bin_counts(candidate)$status, "fail")
  }
  extra_missing <- dplyr::bind_rows(
    bins,
    dplyr::mutate(bins[1, ], bin_code = NA_real_)
  )
  expect_equal(validate_bin_counts(extra_missing)$status, "fail")
})

test_that("cobertura detecta ano inteiro ausente", {
  bins <- tibble::tibble(
    year = 2024L, geo_code = "BR", ranking_id = "RB4"
  )
  coverage <- validate_series_coverage(bins)
  expect_equal(coverage$status, "warn")
  expect_match(coverage$detail, "2017-BR-RB4")
})

test_that("Gini e Atkinson fora de [0, 1] reprovam; Wolfson alto apenas avisa", {
  ok <- run_derived_quality_checks(
    metrics_fixture(), tax_fixture(c(0.05, 0.1)), wealth_fixture(), top_counts_fixture()
  )
  expect_equal(ok$status[ok$check == "bounded_index_range"], "pass")
  expect_equal(ok$status[ok$check == "unstable_index_values"], "pass")

  broken <- validate_index_ranges(metrics_fixture(gini_grouped = c(rep(0.6, 7), 1.4)))
  expect_equal(broken$status[broken$check == "bounded_index_range"], "fail")

  unstable <- validate_index_ranges(metrics_fixture(
    wolfson_grouped = c(rep(0.4, 7), 4.5), palma = c(rep(3.2, 7), 2064)
  ))
  expect_equal(unstable$status[unstable$check == "unstable_index_values"], "warn")
  expect_match(unstable$detail[unstable$check == "unstable_index_values"], "^2 ")
})

test_that("salto anual de Gini vira aviso, não falha", {
  ok <- validate_year_over_year(metrics_fixture())
  expect_equal(ok$status, "pass")

  # O perfil de 2018 na série real: sobe ~0,09 e volta.
  spike <- validate_year_over_year(metrics_fixture(
    gini_grouped = c(0.577, 0.666, 0.584, 0.596, 0.611, 0.602, 0.618, 0.604)
  ))
  expect_equal(spike$status, "warn")
  expect_match(spike$detail, "RB4/2018")
  expect_match(spike$detail, "RB4/2019")
})

test_that("Gini só compara anos consecutivos", {
  metrics <- metrics_fixture()[c(1, 3), ]
  metrics$gini_grouped <- c(0.5, 0.8)
  expect_equal(validate_year_over_year(metrics)$status, "pass")
})

test_that("contagem hierárquica ausente reprova em vez de produzir status NA", {
  bins <- fixture_bin_values() |>
    dplyr::transmute(
      year = 2024L, geo_code = "BR", ranking_id = "RB4",
      bin_code = .data$code, contributors = .data$contributors,
      rank_sum = .data$rank_sum
    )
  bins$contributors[bins$bin_code == 100L] <- NA_real_
  hierarchy <- reconcile_hierarchy(bins)
  expect_true(is.na(hierarchy$contributor_ok))
  checks <- run_quality_checks(dplyr::mutate(
    bins, geo_level = "national", is_leaf = !.data$bin_code %in% c(100L, 110L)
  ))
  expect_equal(checks$status[checks$check == "hierarchical_contributors"], "fail")
  expect_error(assert_quality(checks), "hierarchical_contributors")
})

test_that("assert_quality barra falha e deixa passar aviso", {
  checks <- run_derived_quality_checks(
    metrics_fixture(), tax_fixture(c(0.05, 0.1)), wealth_fixture(), top_counts_fixture()
  )
  expect_silent(assert_quality(checks))
  expect_error(
    assert_quality(validate_effective_rate_range(tax_fixture(c(1.23)))),
    "effective_rate_range"
  )
})

test_that("sem indicadores derivados o portão reprova", {
  empty <- run_derived_quality_checks(
    metrics_fixture()[0, ], tax_fixture(numeric()), wealth_fixture(), top_counts_fixture()
  )
  expect_equal(empty$status, "fail")
})

test_that("razão não interpretável é suprimida e contada, não publicada", {
  bins <- tibble::tibble(
    year = 2024L, geo_level = "national", geo_code = "BR", ranking_id = "RB4",
    bin_code = c(1L, 2L, 3L), is_leaf = TRUE,
    share_lower = c(0, 0.01, 0.02), share_upper = c(0.01, 0.02, 0.03),
    contributors = 100, rank_sum = c(1000, 0, 5), rank_cumulative = 1
  )
  components <- tibble::tibble(
    year = 2024L, geo_level = "national", geo_code = "BR", ranking_id = "RB4",
    bin_code = c(1L, 2L, 3L), component_id = "tax_due",
    value_nominal = c(50, 10, 900)
  )
  rates <- effective_tax_rates(bins, components)

  # Denominador bom: razão normal. Renda nula e imposto acima da renda: NA,
  # nas duas medidas.
  for (medida in c("effective_rate", "rate_adjustment_only")) {
    expect_equal(rates[[medida]][rates$bin_code == 1L], 0.05)
    expect_true(is.na(rates[[medida]][rates$bin_code == 2L]))
    expect_true(is.na(rates[[medida]][rates$bin_code == 3L]))
  }
  # Os valores de origem seguem intactos na tabela.
  expect_equal(rates$tax_due[rates$bin_code == 3L], 900)
  expect_equal(rates$rank_sum[rates$bin_code == 3L], 5)

  checks <- validate_effective_rate_range(rates)
  expect_equal(checks$status[checks$check == "effective_rate_range"], "pass")
  expect_equal(checks$status[checks$check == "effective_rate_coverage"], "warn")
  expect_match(checks$detail[checks$check == "effective_rate_coverage"], "^2 de 3")
})

test_that("razão dívida/renda negativa reprova o portão", {
  ok <- validate_debt_ratio_range(wealth_fixture())
  expect_equal(ok$status, "pass")
  bad <- validate_debt_ratio_range(wealth_fixture(c(0.1, -0.3, NA_real_)))
  expect_equal(bad$status, "fail")
})

test_that("soma das famílias de bens fora do total divulgado reprova", {
  ok <- validate_asset_total_identity(wealth_fixture())
  expect_equal(ok$status, "pass")
  divergente <- wealth_fixture()
  divergente$assets_sum_real <- c(100, 240, 300)
  expect_equal(validate_asset_total_identity(divergente)$status, "fail")
})

test_that("contagem de topo fora da ordem reprova", {
  expect_equal(validate_top_counts_nesting(top_counts_fixture())$status, "pass")
  invertido <- top_counts_fixture(c(1000, 100, 10, 50))
  expect_equal(validate_top_counts_nesting(invertido)$status, "fail")
})
