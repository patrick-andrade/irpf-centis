# Fontes e literatura

Esta pasta reúne as publicações contra as quais os números do irpf-centis podem
ser conferidos: as tabulações oficiais da Receita Federal, os estudos do
Ministério da Fazenda e a literatura brasileira sobre concentração de renda no
topo e tributação efetiva.

O objetivo é permitir que qualquer leitor verifique três coisas:

1. **Dados.** Se a base usada aqui (declarações válidas do IRPF, agrupadas por
   centis) é a mesma das outras publicações, e em que ano.
2. **Fórmulas.** Se renda, imposto e taxa efetiva estão definidos do mesmo
   jeito. A renda principal do estudo é a RB4: a renda total declarada menos
   doações e heranças. Boa parte das diferenças entre estudos vem daqui.
3. **Resultados.** Se os números publicados (participação do 1% mais rico,
   Gini, taxa efetiva no topo) batem com os nossos, e por que não batem quando
   não batem.

## O que há aqui

- [`index.qmd`](index.qmd) — página do site com a bibliografia anotada por
  tema e o confronto entre os valores publicados e os do estudo. No site:
  <https://patrick-andrade.github.io/irpf-centis/fontes/>.
- Uma ficha `.md` por publicação, com nome igual à chave da referência em
  [`reports/references.bib`](../reports/references.bib) e em
  [`config/schema/references.csv`](../config/schema/references.csv). Cada
  ficha traz a referência, o link, os dados e o ano, as definições de renda e
  de imposto, as fórmulas, os números com a página onde aparecem e o que
  conferir contra este estudo.
- Os números citados nas fichas que têm equivalente no estudo estão em
  [`config/schema/literature-benchmarks.csv`](../config/schema/literature-benchmarks.csv),
  uma linha por número, com a chave da fonte e a página.

## Regras

- **Só links.** Nenhum PDF é guardado no repositório. Cada ficha aponta para a
  cópia oficial do documento.
- **Página sempre.** Todo número citado leva a página da publicação. Quando a
  numeração impressa difere da do arquivo PDF, a ficha diz qual foi usada.
- **Definição antes do número.** Um valor só entra no confronto com a
  definição de renda, de imposto e de população que a fonte usou; sem isso a
  comparação engana.
- **Uma chave, três lugares.** Uma publicação nova entra no `.bib`, no
  `references.csv` e, se tiver ficha, com o mesmo nome aqui. O teste
  `tests/testthat/test-fontes.R` confere essa correspondência.
