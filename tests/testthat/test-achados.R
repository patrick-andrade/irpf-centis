test_that("composição por grupo: quatro parcelas que somam 1, dividendos fora dos isentos", {
  ic <- tibble::tibble(
    year = 2024L, geo_code = "BR", ranking_id = "RB4", bin_code = 120L,
    component_id = c("taxable_legal_holder", "financial_income", "dividends", "other_exempt", "inheritance_donations"),
    component_group = c("taxable", "exclusive", "exempt", "exempt", "transfer"),
    value_real = c(10, 20, 40, 30, 999)
  )
  comp <- composicao_por_grupo(ic)
  expect_equal(nrow(comp), 1L)
  expect_equal(comp$share_upper, 1)
  expect_equal(comp$tributavel, 0.1)
  expect_equal(comp$exclusiva, 0.2)
  expect_equal(comp$dividendos, 0.4)
  expect_equal(comp$outros_isentos, 0.3)
})

test_that("composição por grupo: grupo sem renda sai, outra geografia e outro conceito também", {
  quatro <- tibble::tibble(
    component_id = c("taxable_legal_holder", "financial_income", "dividends", "other_exempt"),
    component_group = c("taxable", "exclusive", "exempt", "exempt")
  )
  grupo <- function(geo, ranking, bin, valores) {
    tibble::tibble(year = 2024L, geo_code = geo, ranking_id = ranking, bin_code = bin, quatro, value_real = valores)
  }
  ic <- dplyr::bind_rows(
    grupo("BR", "RB4", 1L, c(0, 0, 0, 0)),
    grupo("BR", "RB4", 50L, c(5, 0, 0, 0)),
    grupo("SP", "RB4", 50L, c(5, 5, 5, 5)),
    grupo("BR", "RB1", 50L, c(5, 5, 5, 5))
  )
  comp <- composicao_por_grupo(ic)
  expect_equal(comp$bin_code, 50L)
  expect_equal(comp$tributavel, 1)
  expect_equal(comp$dividendos, 0)
})

test_that("composição por grupo: tipo ausente deixa o grupo incompleto, sem virar zero", {
  ic <- tibble::tibble(
    year = 2024L, geo_code = "BR", ranking_id = "RB4",
    bin_code = c(50L, 50L, 50L, 50L, 60L, 60L, 60L, 60L, 70L, 70L, 70L),
    component_id = rep(c("taxable_legal_holder", "financial_income", "dividends", "other_exempt"), length.out = 11),
    component_group = rep(c("taxable", "exclusive", "exempt", "exempt"), length.out = 11),
    # 50: completo, com um valor parcial ausente; 60: dividendos todo ausente;
    # 70: sem linha de outros isentos.
    value_real = c(10, 20, 40, 30, 10, 20, NA, 30, 10, 20, 40)
  )
  ic <- dplyr::bind_rows(ic, tibble::tibble(
    year = 2024L, geo_code = "BR", ranking_id = "RB4", bin_code = 50L,
    component_id = "taxable_legal_dependents", component_group = "taxable", value_real = NA_real_
  ))
  comp <- composicao_por_grupo(ic)
  expect_equal(comp$bin_code, c(50L, 60L, 70L))
  expect_equal(comp$tributavel[comp$bin_code == 50L], 0.1)
  incompletos <- comp[comp$bin_code != 50L, tipos_renda_achados]
  expect_true(all(is.na(as.matrix(incompletos))))
})

test_that("limite superior: centis, décimos e centésimos do topo", {
  expect_equal(limite_superior_grupo(c(50L, 99L, 101L, 109L, 111L, 120L)),
               c(0.5, 0.99, 0.991, 0.999, 0.9991, 1))
})
