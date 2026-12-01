# Página de fontes: os valores de referência só servem para conferir o estudo
# se cada um disser de onde veio (chave, página) e se a ficha da publicação
# existir. Estes testes travam essa ligação.

benchmarks <- ler_benchmarks()
referencias <- read_schema("references")

test_that("valores de referência seguem o contrato de colunas", {
  expect_equal(
    names(benchmarks),
    c("benchmark_id", "indicator", "group", "year", "value", "unit", "definition", "source_key", "page", "note")
  )
  expect_false(anyDuplicated(benchmarks$benchmark_id) > 0)
  expect_true(all(benchmarks$unit %in% c("percent", "index", "brl", "brl_bilhoes", "brl_mil", "milhoes", "mil", "count")))
  expect_false(anyNA(suppressWarnings(as.numeric(benchmarks$value))))
  for (coluna in c("indicator", "group", "definition", "source_key", "page")) {
    vazios <- benchmarks$benchmark_id[is.na(benchmarks[[coluna]]) | !nzchar(benchmarks[[coluna]])]
    expect_equal(vazios, character(0), label = paste0("valores sem '", coluna, "'"))
  }
})

test_that("toda fonte citada nos valores de referência tem referência e ficha", {
  expect_equal(setdiff(benchmarks$source_key, referencias$key), character(0))
  fichas <- sub("\\.md$", "", list.files(project_path("fontes"), pattern = "\\.md$"))
  fichas <- setdiff(fichas, "README")
  expect_equal(setdiff(benchmarks$source_key, fichas), character(0))
  # O nome da ficha é a chave da referência: é por ela que a tabela liga a
  # linha à ficha.
  expect_equal(setdiff(fichas, referencias$key), character(0))
})

test_that("as chaves usadas pela taxa efetiva existem", {
  expect_true(all(c("fazenda_spe2025", "gobetti2025") %in% referencias$key))
})

test_that("autoria curta lida com pessoas e instituições", {
  expect_equal(
    citacao_curta(c(
      "Medeiros, M., Souza, P. H. G. F. & Castro, F. A. (2015). O Topo.",
      "Esteban, J.-M. & Ray, D. (1994). On the Measurement.",
      "Morgan, M. (2017). Extreme.",
      "Receita Federal do Brasil (2026). Distribuição."
    )),
    c("Medeiros, Souza e Castro (2015)", "Esteban e Ray (1994)", "Morgan (2017)", "Receita Federal do Brasil (2026)")
  )
})

test_that("números da literatura saem em pt-BR com a precisão da fonte", {
  expect_equal(formatar_benchmark(c(8.54, 12, 0.6), "percent"), c("8,54%", "12%", "0,6%"))
  expect_equal(formatar_benchmark(0.513, "index"), "0,513")
  # Do CSV, o texto mantém os zeros que a fonte publicou.
  expect_equal(formatar_benchmark(c("7.0", "40569713", "4743.95"), c("percent", "count", "brl_bilhoes")),
               c("7,0%", "40.569.713", "R$ 4.743,95 bi"))
})

test_that("sem o JSON do pipeline, o nosso valor fica com traço; com ele, aparece", {
  semjson <- confronto_literatura(nossos = ler_nossos_valores(tempfile(fileext = ".json")))
  expect_true(all(semjson$`Nosso valor` == "—"))

  caminho <- tempfile(fileext = ".json")
  jsonlite::write_json(
    list(valores = data.frame(benchmark_id = benchmarks$benchmark_id[[1]], value = 1.5)),
    caminho, auto_unbox = TRUE
  )
  comjson <- confronto_literatura(nossos = ler_nossos_valores(caminho))
  expect_false(comjson$`Nosso valor`[[1]] == "—")
  expect_true(all(comjson$`Nosso valor`[-1] == "—"))
  expect_match(comjson$Fonte[[1]], paste0("](", benchmarks$source_key[[1]], ".md)"), fixed = TRUE)
})

test_that("cada tema vira uma tabela com legenda", {
  md <- confronto_markdown(confronto_literatura(nossos = ler_nossos_valores(tempfile())))
  expect_true(any(grepl("^### Taxa efetiva", md)))
  expect_true(any(grepl("^### Concentração no topo", md)))
  expect_true(any(grepl("^Table: ", md)) || any(grepl("^: ", md)))
})

test_that("o glossário aponta para a página de fontes", {
  texto <- readLines(project_path("glossario.qmd"), encoding = "UTF-8", warn = FALSE)
  expect_true(any(grepl("fontes/index.qmd", texto, fixed = TRUE)))
})

test_that("nossos valores do confronto usam ids que existem no CSV de referência", {
  e <- fixture_sintetica()
  v <- valores_literatura(e$metrics, e$effective_tax)$valores
  expect_gt(nrow(v), 0L)
  expect_true(all(v$benchmark_id %in% benchmarks$benchmark_id))
  expect_true(all(is.finite(v$value)))
})

test_that("o Gini comparado ao da SPE sai da renda bruta da alíquota, não da RB4", {
  e <- fixture_sintetica()
  # A fixture cobre 2023 e 2024; o Gini da SPE é de 2022.
  e$effective_tax$year[e$effective_tax$year == 2024L] <- 2022L
  antes <- valores_literatura(e$metrics, e$effective_tax)$valores
  topo <- e$effective_tax$year == 2022L & e$effective_tax$share_lower >= 0.99 - 1e-9
  e$effective_tax$income_gross[topo] <- 2 * e$effective_tax$income_gross[topo]
  depois <- valores_literatura(e$metrics, e$effective_tax)$valores
  valor <- function(v, id) v$value[v$benchmark_id == id]
  expect_length(valor(antes, "spe2025_gini_declarantes"), 1L)
  expect_gt(valor(depois, "spe2025_gini_declarantes"), valor(antes, "spe2025_gini_declarantes"))
})
