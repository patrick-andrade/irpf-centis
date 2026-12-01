# Rendimentos de sócio do Simples (R/simples.R): recebedores pela ordenação
# RB9, composição pela RB4, carga e o assalariado puro de comparação.

# Folhas sintéticas de um ano e uma geografia: 1–99, 101–109 e 111–120.
folhas_sinteticas <- function(ranking, rank_upper, rank_sum, contributors = 100, year = 2024L,
                              geo_code = "BR", deflator = 1) {
  codigos <- c(1:99, 101:109, 111:120)
  n <- length(codigos)
  share_upper <- c((1:99) / 100, 0.99 + (1:9) / 1000, 0.999 + (1:10) / 10000)
  contrib <- c(rep(contributors, 99), rep(contributors / 10, 9), rep(contributors / 100, 10))
  tibble::tibble(
    year = year, geo_level = ifelse(geo_code == "BR", "national", "state"), geo_code = geo_code,
    ranking_id = ranking, bin_code = codigos, is_leaf = TRUE,
    share_lower = c(0, utils::head(share_upper, -1)), share_upper = share_upper,
    contributors = contrib, rank_upper = rep_len(rank_upper, n), rank_sum = rep_len(rank_sum, n),
    deflator_to_2024 = deflator
  )
}

componentes_de <- function(bins, valores) {
  # `valores`: lista nomeada de vetores por folha (ou escalares).
  purrr::imap_dfr(valores, function(v, id) {
    dplyr::mutate(bins[, c("year", "geo_level", "geo_code", "ranking_id", "bin_code")],
                  component_id = id, value_nominal = rep_len(v, nrow(bins)))
  })
}

test_that("assalariado puro: tabela anual, INSS ou desconto simplificado e 13º", {
  # 2024, R$ 10 mil por mês (13 salários): base de 12 salários = 120.000;
  # desconto simplificado (16.754,34) supera o INSS no teto (12 × 908,85).
  base <- 120000 - 16754.34
  ajuste <- base * 0.275 - 10740.98
  expect_equal(aliquota_assalariado(130000, 2024, com_13 = FALSE), ajuste / 130000, tolerance = 1e-9)
  expect_equal(aliquota_assalariado(130000, 2024, com_13 = TRUE), ajuste * 13 / 12 / 130000, tolerance = 1e-9)
  # Abaixo da faixa isenta, nada.
  expect_equal(aliquota_assalariado(20000, 2017), 0)
  expect_true(is.na(aliquota_assalariado(100000, 2010)))
  # O salário equivalente devolve a mesma alíquota.
  alvo <- aliquota_assalariado(13 * 5000, 2024)
  expect_equal(salario_equivalente(alvo, 2024), 5000, tolerance = 1)
})

test_that("recebedores: faixa a partir do grupo de fronteira", {
  # Centis 1–97 com Simples zero; centil 98 é a fronteira (teto 100, média 10);
  # do 99 em diante todos recebem.
  upper <- c(rep(0, 97), 100, seq(1000, by = 1000, length.out = 19))
  soma <- c(rep(0, 97), 10 * 100, upper[99:117] * 50)
  bins <- folhas_sinteticas("RB9", upper, soma)
  r <- simples_recebedores(bins)
  cheios <- 100 + 9 * 10 + 10 * 1
  expect_equal(r$grupo_fronteira, 98L)
  expect_equal(r$recebedores_min, cheios + 100 * 0.1)
  expect_equal(r$recebedores, cheios + 100 * 0.2)
  expect_equal(r$recebedores_max, cheios + 100)
  expect_equal(r$recebedores_share, r$recebedores / sum(bins$contributors))
  # Limiar dentro do grupo aberto do topo: sem estimativa.
  f <- bins[order(bins$bin_code), ]
  expect_true(is.na(simples_acima_de(f, 1e9)[["n"]]))
  # Limiar no limite de um grupo: conta só os grupos acima, sem interpolar.
  acima <- simples_acima_de(f, f$rank_upper[f$bin_code == 111])
  expect_equal(acima[["n"]], 9 * 1)
})

test_that("grupos da RB4: parcelas sobre a soma publicada e fatias do total", {
  bins <- folhas_sinteticas("RB4", rank_upper = 1, rank_sum = 1000)
  comp <- componentes_de(bins, list(
    simple_business_income = ifelse(bins$bin_code %in% 91:99, 100, 0),
    taxable_legal_holder = 600, taxable_legal_dependents = 0, dividends = 50, tax_due = 10
  ))
  g <- simples_grupos_rb4(bins, comp)
  p90 <- g[g$grupo == "P90-99", ]
  expect_equal(p90$simples_share, 0.1)
  expect_equal(p90$pj_share, 0.6)
  expect_equal(p90$fatia_simples, 1)
  expect_equal(g$fatia_renda[g$grupo == "Total"], 1)
  expect_equal(p90$renda_media_real, 1000 / 100)
})

test_that("carga: exclusivo só quando a tabela de alíquota o traz, e camadas corporativas", {
  d <- tibble::tibble(renda = 1000, tax_due = 10, tax_exclusive_est = 0,
                      simple_business_income = 800, dividends = 100)
  p <- list(irpj_csll_simples = 0.064, irpj_csll_dividendos = 0.17)
  c0 <- simples_carga(d, p)
  expect_equal(c0$aliq_pf, 0.01)
  corp_s <- 800 * 0.064 / 0.936
  expect_equal(c0$aliq_pf_simples, (10 + corp_s) / (1000 + corp_s))
  corp_d <- 100 * 0.17 / 0.83
  expect_equal(c0$aliq_total, (10 + corp_s + corp_d) / (1000 + corp_s + corp_d))
  d$tax_exclusive_est <- 5
  expect_equal(simples_carga(d, p)$aliq_pf, 15 / 1005)
  expect_false(simples_tem_exclusivo(tibble::tibble(tax_due = 1)))
  expect_true(simples_tem_exclusivo(tibble::tibble(tax_due = 1, tax_exclusive_est = 1)))
})

test_that("RB9: renda reconstruída pelas colunas e grupo da RB4 de mesma renda", {
  rb9 <- folhas_sinteticas("RB9", rank_upper = c(rep(0, 96), seq(10, by = 10, length.out = 21)),
                           rank_sum = c(rep(0, 96), rep(5000, 21)))
  rb4 <- folhas_sinteticas("RB4", rank_upper = 1, rank_sum = seq(100, by = 100, length.out = 117) * 100)
  bins <- dplyr::bind_rows(rb9, rb4)
  comp <- dplyr::bind_rows(
    componentes_de(rb9, list(simple_business_income = rb9$rank_sum, taxable_legal_holder = 1000,
                             accumulated_income = 100, tax_due = 50)),
    componentes_de(rb4, list(taxable_legal_holder = rb4$rank_sum, tax_due = rb4$rank_sum * 0.1))
  )
  g <- simples_grupos_rb9(bins, comp, effective_tax = NULL)
  c99 <- g[g$bin_code == 99, ]
  # Renda = Simples + PJ + RRA: o RRA entra na renda (o exclusivo de RRA não tem imposto).
  expect_equal(c99$renda_media_real, (5000 + 1000 + 100) / 100)
  expect_equal(c99$simples_share_renda, 5000 / 6100)
  expect_equal(c99$aliq_pf, 50 / 6100)
  expect_setequal(g$bin_code, c(97:99, 100, 101:109, 110))
  expect_false(120 %in% g$bin_code)
  # Renda média de 61 por declaração: o grupo da RB4 mais próximo é o centil 1
  # (média de 100), com alíquota de 10%.
  expect_equal(c99$rb4_aliq_pf, 0.1)
})

test_that("saída do site: um arquivo por geografia e o resumo nacional, com LF", {
  rb9 <- dplyr::bind_rows(
    folhas_sinteticas("RB9", c(rep(0, 96), seq(10, by = 10, length.out = 21)), c(rep(0, 96), rep(500, 21))),
    folhas_sinteticas("RB9", c(rep(0, 96), seq(10, by = 10, length.out = 21)), c(rep(0, 96), rep(500, 21)), geo_code = "SP")
  )
  rb4 <- dplyr::bind_rows(
    folhas_sinteticas("RB4", 1, 1000), folhas_sinteticas("RB4", 1, 1000, geo_code = "SP")
  )
  bins <- dplyr::bind_rows(rb9, rb4)
  comp <- dplyr::bind_rows(
    componentes_de(rb9, list(simple_business_income = rb9$rank_sum, taxable_legal_holder = 100, tax_due = 5)),
    componentes_de(rb4, list(simple_business_income = 50, taxable_legal_holder = 900, tax_due = 50))
  )
  destino <- withr::local_tempdir()
  caminhos <- write_simples_site_data(bins, comp, effective_tax = NULL, destino = destino)
  expect_setequal(basename(caminhos), c("BR.json", "SP.json", "simples-brasil.json"))
  for (arquivo in caminhos) {
    bytes <- readBin(arquivo, "raw", file.size(arquivo))
    expect_false(any(bytes == as.raw(0x0d)))
  }
  br <- jsonlite::read_json(file.path(destino, "simples-brasil.json"), simplifyVector = FALSE)
  expect_false(br$inclui_imposto_exclusivo)
  expect_equal(br$premissas$irpj_csll_simples, 0.064)
  expect_type(br$resumo$frase_recebedores, "list")
  sp <- jsonlite::read_json(file.path(destino, "simples", "SP.json"), simplifyVector = FALSE)
  expect_true(all(c("centis", "grupos", "recebedores", "frases") %in% names(sp)))
})

test_that("contratos do Simples: tabela anual completa e referências conhecidas", {
  tabela <- read_schema("irpf-tabela-anual")
  expect_equal(sort(unique(tabela$year)), 2017:2024)
  expect_true(all(table(tabela$year) == 5L))
  expect_true(all(is.na(tabela$limite_superior[tabela$faixa == 5])))
  premissas <- read_schema("simples-premissas")
  chaves <- unlist(strsplit(stats::na.omit(premissas$reference_keys), ";"))
  expect_true(all(chaves %in% read_schema("references")$key))
})
