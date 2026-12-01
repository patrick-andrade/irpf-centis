report_metrics_fixture <- function() {
  bundle <- fixture_sintetica()
  bundle$metrics |>
    dplyr::bind_rows(
      bundle$metrics |>
        dplyr::filter(.data$geo_code == "BR") |>
        dplyr::mutate(ranking_id = "RTB", gini_grouped = .data$gini_grouped + 0.02)
    )
}

test_that("tabela estadual usa renda média real com rótulo de 2024", {
  metrics <- report_metrics_fixture()
  table <- latest_metrics_table(metrics)
  expect_true("Renda média (R$ de 2024)" %in% names(table))
  # Nome por extenso: código de UF não é leitura de público geral.
  expect_setequal(table$`Unidade da Federação`, c("São Paulo", "Rio de Janeiro"))
  expect_false("UF" %in% names(table))
})

test_that("achados do sumário usam vírgula decimal e não inventam variação", {
  metrics <- report_metrics_fixture()
  achados <- executive_findings(metrics)
  # "19.8%" e "0.577" eram impressos por sprintf em texto em português.
  expect_false(any(grepl("[0-9][.][0-9]", achados)))
  expect_true(any(grepl("0,550", achados, fixed = TRUE)))
  # O fixture não muda entre os dois anos: a frase não pode dizer "diminuiu".
  expect_true(any(grepl("manteve-se em 20,0%", achados, fixed = TRUE)))
  expect_false(any(grepl("diminuiu", achados)))

  subiu <- metrics
  subiu$top_1_share[subiu$year == 2024] <- 0.25
  expect_true(any(grepl("aumentou de 20,0% para 25,0%", executive_findings(subiu), fixed = TRUE)))
})

test_that("participação com grupo fixo isola o crescimento do universo", {
  # Ano 1: 100 declarações; ano 2: as mesmas 100 mais 100 de renda zero na base.
  folhas <- c(1:99, 101:109, 111:120)
  grupo <- function(ano, n_base) {
    tibble::tibble(
      year = ano, ranking_id = "RB4", geo_code = "BR", bin_code = folhas,
      share_lower = seq(0, 1, length.out = length(folhas) + 1)[-(length(folhas) + 1)],
      contributors = c(n_base, rep(1, length(folhas) - 1L)),
      rank_sum = c(0, seq_len(length(folhas) - 1L))
    )
  }
  bins <- dplyr::bind_rows(grupo(2017, 1), grupo(2024, 101))
  r <- participacao_grupo_fixo(bins, fracao = 0.05)
  expect_equal(r$year, c(2017, 2024))
  expect_equal(r$tamanho, c(6, 6))
  # Com o grupo fixo, a participação não muda: só entrou gente sem renda.
  expect_equal(r$fixo[[1]], r$fixo[[2]])
  # O grupo proporcional cresce com o universo e desce na distribuição.
  expect_gt(r$publicado[[2]], r$fixo[[2]])
})

test_that("achados do sumário trazem a alíquota do pico e do topo, sem partir de 2018", {
  folhas <- c(1:99, 101:109, 111:120)
  taxas <- function(ano, topo, meio) {
    tibble::tibble(
      year = ano, geo_code = "BR", ranking_id = "RB4", bin_code = folhas,
      effective_rate = dplyr::case_when(
        folhas == 120L ~ topo, folhas == 94L ~ 0.12, folhas == 50L ~ meio,
        folhas <= 10L ~ 0.30, TRUE ~ 0.05
      )
    )
  }
  # 2018 com o topo inflado, como na fonte: não pode ser o ponto de partida.
  et <- dplyr::bind_rows(taxas(2018L, 0.22, 0.017), taxas(2019L, 0.063, 0.018), taxas(2024L, 0.044, 0.029))
  achados <- executive_findings(report_metrics_fixture(), et)
  expect_true(any(grepl("chegou a 12,0% no centil 94 e caiu a 4,4%", achados, fixed = TRUE)))
  expect_true(any(grepl("Entre 2019 e 2024, a alíquota efetiva do 0,01% de maior renda diminuiu de 6,3% para 4,4%; a do centil 50 aumentou de 1,8% para 2,9%.", achados, fixed = TRUE)))
  expect_false(any(grepl("Wolfson", achados)))
  # Sem a tabela de alíquotas, as frases de imposto somem e o resto fica.
  expect_false(any(grepl("alíquota", executive_findings(report_metrics_fixture()))))
})
