# Página de fontes do site (fontes/index.qmd): bibliografia anotada e
# confronto com a literatura.
#
# Os valores de referência vêm de config/schema/literature-benchmarks.csv, uma
# linha por número publicado, com a página onde ele aparece. A coluna "Nosso
# valor" é lida de explorar/dados/literatura.json quando o pipeline passar a
# escrever esse arquivo, no formato
#
#   {"valores": [{"benchmark_id": "...", "value": 0.0}, ...]}
#
# com `value` na mesma unidade da linha do CSV. Sem o arquivo, ou sem a linha,
# a coluna mostra um traço. Como a página é congelada (freeze: auto), ela
# precisa ser renderizada de novo quando o JSON mudar.

# O valor é lido como texto para manter a precisão publicada: "7.0" continua
# "7,0%", como na fonte, em vez de virar "7%".
ler_benchmarks <- function() {
  readr::read_csv(
    project_path("config", "schema", "literature-benchmarks.csv"),
    col_types = readr::cols(.default = readr::col_character()),
    na = c("", "NA")
  )
}

ler_nossos_valores <- function(caminho = project_path("explorar", "dados", "literatura.json")) {
  vazio <- tibble::tibble(benchmark_id = character(), value = numeric())
  if (!file.exists(caminho)) return(vazio)
  dados <- jsonlite::fromJSON(caminho, simplifyDataFrame = TRUE)
  valores <- dados$valores
  if (is.null(valores) || length(valores) == 0L) return(vazio)
  tibble::tibble(
    benchmark_id = as.character(valores$benchmark_id),
    value = as.numeric(valores$value)
  )
}

# Número em pt-BR com a precisão com que foi escrito: "8.54" vira "8,54",
# "7.0" vira "7,0" e 40569713 vira "40.569.713". Aceita texto (o valor do CSV)
# ou número (o valor do pipeline), que sai sem zeros acrescentados.
numero_ptbr <- function(x) {
  vapply(x, function(v) {
    if (is.na(v)) return(NA_character_)
    texto <- if (is.numeric(v)) format(v, scientific = FALSE, trim = TRUE, digits = 15) else trimws(v)
    partes <- strsplit(texto, ".", fixed = TRUE)[[1]]
    sinal <- if (startsWith(partes[[1]], "-")) "-" else ""
    inteira <- sub("^-", "", partes[[1]])
    inteira <- gsub("(?<=[0-9])(?=([0-9]{3})+$)", ".", inteira, perl = TRUE)
    paste0(sinal, inteira, if (length(partes) > 1L) paste0(",", partes[[2]]) else "")
  }, character(1), USE.NAMES = FALSE)
}

formatar_benchmark <- function(valor, unidade) {
  texto <- numero_ptbr(valor)
  sufixo <- dplyr::case_when(
    unidade == "percent" ~ "%",
    unidade == "brl_bilhoes" ~ " bi",
    unidade == "brl_mil" ~ " mil",
    unidade == "milhoes" ~ " milhões",
    unidade == "mil" ~ " mil",
    TRUE ~ ""
  )
  prefixo <- ifelse(unidade %in% c("brl", "brl_bilhoes", "brl_mil"), "R$ ", "")
  ifelse(is.na(texto), NA_character_, paste0(prefixo, texto, sufixo))
}

# Autoria curta a partir da citação do contrato de referências:
# "Medeiros, M., Souza, P. H. G. F. & Castro, F. A. (2015). …" vira
# "Medeiros, Souza e Castro (2015)"; autor institucional fica como está.
citacao_curta <- function(citacao) {
  vapply(citacao, function(texto) {
    partes <- regmatches(texto, regexec("^(.*?) \\((\\d{4}[a-z]?)\\)", texto))[[1]]
    if (length(partes) == 0L) return(texto)
    autores <- partes[[2]]
    ano <- partes[[3]]
    pedacos <- trimws(unlist(strsplit(autores, ",| & ")))
    pedacos <- pedacos[nzchar(pedacos)]
    iniciais <- grepl("^([A-ZÀ-Ý]\\.[ -]?)+$", pedacos)
    sobrenomes <- if (any(iniciais)) pedacos[!iniciais] else autores
    nomes <- if (length(sobrenomes) <= 1L) {
      sobrenomes
    } else if (length(sobrenomes) <= 3L) {
      paste0(paste(utils::head(sobrenomes, -1L), collapse = ", "), " e ", utils::tail(sobrenomes, 1L))
    } else {
      paste0(sobrenomes[[1]], " et al.")
    }
    paste0(nomes, " (", ano, ")")
  }, character(1), USE.NAMES = FALSE)
}

# Autoria institucional repete o mesmo nome em publicações diferentes do mesmo
# ano; para essas, o rótulo curto diz qual é o documento.
rotulos_fonte <- c(
  fazenda_spe2025 = "SPE (2025), PL 1.087",
  fazenda_relatorio2023 = "SPE (2023), relatório",
  fazenda_relatorio2025 = "SPE (2025), relatório",
  fazenda_retrato2025 = "MF (2025), retrato",
  cetad_nota023_2025 = "Nota Cetad 023/2025",
  cetad_nota134_2025 = "Nota Cetad 134/2025",
  rfb_grandes_numeros = "RFB, Grandes Números",
  rfb_centis = "RFB, centis",
  gobetti2024 = "Gobetti (2024b), Carta 65",
  gobetti_ibre2024 = "Gobetti (2024a), FGV/Ibre",
  wid_brasil2026 = "WID (2026)"
)

rotulo_da_fonte <- function(chave, citacao) {
  rotulo <- unname(rotulos_fonte[chave])
  ifelse(is.na(rotulo), citacao_curta(citacao), rotulo)
}

# Uma referência do contrato como texto markdown corrido, com o link.
referencia_markdown <- function(chave, referencias = read_schema("references")) {
  sub("^- ", "", referencias_markdown(chave, referencias))
}

# Temas do confronto, pelo identificador do indicador. Onde o projeto já tem o
# indicador, o identificador é o de config/schema/indicators.csv (top_1_share,
# gini_grouped, effective_rate); os demais só existem na literatura e ganham
# rótulo aqui. A ordem dos temas é a da página.
temas_confronto <- c(
  "^(effective_rate|kakwani|gini_after_tax)" = "Taxa efetiva e progressividade",
  "^(top_|bottom_|gini)" = "Concentração no topo",
  "." = "Totais e contagens"
)

rotulos_extras <- c(
  effective_rate_peak = "Alíquota efetiva máxima",
  effective_rate_with_corporate = "Alíquota efetiva com IRPJ/CSLL",
  effective_rate_all_taxes = "Alíquota efetiva de todos os tributos",
  kakwani = "Índice de Kakwani",
  gini_after_tax = "Gini depois do IRPF",
  filers = "Declarantes",
  total_income = "Renda RB4 total"
)

tema_do_indicador <- function(indicador) {
  vapply(indicador, function(id) {
    unname(temas_confronto[which(vapply(names(temas_confronto), grepl, logical(1), x = id))[[1]]])
  }, character(1), USE.NAMES = FALSE)
}

rotulo_do_indicador <- function(indicador, indicadores = read_schema("indicators")) {
  rotulo <- indicadores$short_label[match(indicador, indicadores$indicator_id)]
  rotulo <- ifelse(is.na(rotulo), unname(rotulos_extras[indicador]), rotulo)
  ifelse(is.na(rotulo), indicador, rotulo)
}

# Linhas do confronto prontas para exibir: valor da literatura e nosso valor
# formatados, fonte com página e link para a ficha da publicação.
confronto_literatura <- function(benchmarks = ler_benchmarks(),
                                 referencias = read_schema("references"),
                                 nossos = ler_nossos_valores(),
                                 indicadores = read_schema("indicators"),
                                 prefixo_ficha = "") {
  faltam <- setdiff(benchmarks$source_key, referencias$key)
  if (length(faltam) > 0L) {
    stop("Valores de referência citam chaves fora de references.csv: ", paste(faltam, collapse = ", "), call. = FALSE)
  }
  citacoes <- referencias$citation[match(benchmarks$source_key, referencias$key)]
  nosso <- nossos$value[match(benchmarks$benchmark_id, nossos$benchmark_id)]
  # Página impressa vira "p. 15"; referências de outro tipo (folha, tabela,
  # variável do WID) ficam como a fonte as nomeia.
  pagina <- dplyr::case_when(
    is.na(benchmarks$page) | !nzchar(benchmarks$page) ~ "",
    grepl("^[0-9]", benchmarks$page) ~ paste0(", p. ", benchmarks$page),
    TRUE ~ paste0(", ", benchmarks$page)
  )
  definicao <- ifelse(
    is.na(benchmarks$note) | !nzchar(benchmarks$note),
    benchmarks$definition,
    paste0(benchmarks$definition, " *", benchmarks$note, "*")
  )
  tibble::tibble(
    benchmark_id = benchmarks$benchmark_id,
    tema = tema_do_indicador(benchmarks$indicator),
    Indicador = rotulo_do_indicador(benchmarks$indicator, indicadores),
    Grupo = benchmarks$group,
    Ano = as.character(benchmarks$year),
    Literatura = formatar_benchmark(benchmarks$value, benchmarks$unit),
    `Nosso valor` = ifelse(is.na(nosso), "—", formatar_benchmark(nosso, benchmarks$unit)),
    Fonte = sprintf("[%s](%s%s.md)%s", rotulo_da_fonte(benchmarks$source_key, citacoes), prefixo_ficha, benchmarks$source_key, pagina),
    `Definição na fonte` = definicao
  )
}

# Tabelas markdown do confronto, uma por tema, para `results: asis`. A tabela
# traz só os números; a fonte com a página e a definição usada pela fonte são
# longas demais para colunas legíveis na largura do texto e vão numa lista
# numerada logo abaixo, ligada à linha pelo número.
confronto_markdown <- function(linhas = confronto_literatura()) {
  temas <- unique(unname(temas_confronto))
  temas <- temas[temas %in% linhas$tema]
  unlist(lapply(temas, function(tema) {
    bloco <- linhas[linhas$tema == tema, , drop = FALSE]
    tabela <- cbind(
      tibble::tibble(`Nº` = as.character(seq_len(nrow(bloco)))),
      bloco[, c("Indicador", "Grupo", "Ano", "Literatura", "Nosso valor"), drop = FALSE]
    )
    c(
      paste0("### ", tema),
      "",
      as.character(knitr::kable(tabela, format = "pipe", caption = paste0(tema, ": valores publicados e valor do irpf-centis"))),
      "",
      "Fonte e definição de cada linha:",
      "",
      paste0(seq_len(nrow(bloco)), ". ", bloco$Fonte, ". ", bloco$`Definição na fonte`),
      ""
    )
  }))
}

# Nossos valores para as linhas do confronto que têm equivalente direto no
# estudo: mesmo universo (declarações), mesmo ano e mesma definição. As demais
# (adultos, outros anos, outros tributos, outra fórmula de alíquota) ficam sem
# valor e a página mostra um traço. Unidades como no CSV: "percent" em pontos
# percentuais, "index" como fração, "brl_bilhoes" em bilhões de reais.
#
# O Gini do estudo do PL 1.087 e o top 10% do relatório de 2025 são medidos
# sobre a "renda bruta estimada": a RB4 com o imposto exclusivo estimado e, em
# 2023, com a troca das aplicações e outros exclusivos pelos valores de 2022
# corrigidos. Para eles, os valores saem de `income_gross` da tabela da
# alíquota (0,6061 contra 0,6062; 51,95% contra 52%). As participações da
# Tabela 1 do estudo do PL coincidem com a RB4 publicada (51,59/23,84/11,88
# contra 51,6/23,8/11,9), e as do relatório de 2023 usam a renda declarada sem
# doações e heranças; essas ficam com a RB4.
valores_literatura <- function(metrics, effective_tax) {
  br <- metrics[metrics$geo_code == "BR" & metrics$ranking_id == "RB4", , drop = FALSE]
  et <- effective_tax[effective_tax$geo_code == "BR" & effective_tax$ranking_id == "RB4", , drop = FALSE]
  metrica <- function(ano, coluna) {
    v <- br[[coluna]][br$year == ano]
    if (length(v) == 1L) v else NA_real_
  }
  taxa <- function(ano, grupo) {
    v <- et$effective_rate[et$year == ano & et$bin_code == grupo]
    if (length(v) == 1L) 100 * v else NA_real_
  }
  # Pico entre os centis 11 e 99, como nos gráficos (os 10 primeiros, de renda
  # quase nula, ficam fora também no relatório da SPE).
  pico <- function(ano) {
    v <- et$effective_rate[et$year == ano & et$bin_code > 10L & et$bin_code <= 99L]
    if (length(v) > 0L) 100 * max(v, na.rm = TRUE) else NA_real_
  }
  bruta <- function(ano) {
    d <- et[et$year == ano, , drop = FALSE]
    d$rank_sum <- d$income_gross
    d$rank_mean <- dplyr::if_else(d$contributors > 0, d$income_gross / d$contributors, NA_real_)
    d
  }
  participacao_bruta <- function(ano, proporcao) {
    d <- bruta(ano)
    if (nrow(d) == 0L) NA_real_ else income_share_top(d, proporcao)
  }
  gini_bruto <- function(ano) {
    d <- bruta(ano)
    if (nrow(d) == 0L) NA_real_ else grouped_gini(d)
  }
  pp <- function(x) round(x, 2)
  valores <- c(
    spe2025_taxa_pico = pp(pico(2022L)),
    spe2025_taxa_topo07 = pp(taxa(2022L, 104L)),
    spe2025_taxa_topo001 = pp(taxa(2022L, 120L)),
    relatorio2025_taxa_pico = pp(pico(2023L)),
    relatorio2025_taxa_topo001 = pp(taxa(2023L, 120L)),
    spe2025_top10 = pp(100 * metrica(2022L, "top_10_share")),
    spe2025_top1 = pp(100 * metrica(2022L, "top_1_share")),
    spe2025_top01 = pp(100 * metrica(2022L, "top_0_1_share")),
    relatorio2023_top10 = pp(100 * metrica(2022L, "top_10_share")),
    relatorio2023_top01 = pp(100 * metrica(2022L, "top_0_1_share")),
    relatorio2025_top10 = pp(100 * participacao_bruta(2023L, 0.10)),
    spe2025_gini_declarantes = round(gini_bruto(2022L), 4),
    gn_declarantes_2022 = metrica(2022L, "contributors"),
    gn_declarantes_2024 = metrica(2024L, "contributors"),
    gn_rb4_2022 = pp(metrica(2022L, "income_total") / 1e9),
    gn_rb4_2024 = pp(metrica(2024L, "income_total") / 1e9)
  )
  valores <- valores[is.finite(valores)]
  list(valores = data.frame(benchmark_id = names(valores), value = unname(valores)))
}
