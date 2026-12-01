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
  ic <- tibble::tibble(
    year = 2024L, geo_code = c("BR", "BR", "SP", "BR"), ranking_id = c("RB4", "RB4", "RB4", "RB1"),
    bin_code = c(1L, 50L, 50L, 50L),
    component_id = "taxable_legal_holder", component_group = "taxable",
    value_real = c(0, 5, 5, 5)
  )
  comp <- composicao_por_grupo(ic)
  expect_equal(comp$bin_code, 50L)
  expect_equal(comp$tributavel, 1)
  expect_equal(comp$dividendos, 0)
})

test_that("limite superior: centis, décimos e centésimos do topo", {
  expect_equal(limite_superior_grupo(c(50L, 99L, 101L, 109L, 111L, 120L)),
               c(0.5, 0.99, 0.991, 0.999, 0.9991, 1))
})
