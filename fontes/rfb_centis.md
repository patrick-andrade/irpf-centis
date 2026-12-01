---
title: "Receita Federal: distribuição da renda por centis"
description: "Ficha de leitura: as tabelas por centis de declarantes que são a base de dados do irpf-centis, com universo, ordenações e campo de imposto."
---

**Referência.** Receita Federal do Brasil, Centro de Estudos Tributários e
Aduaneiros (Cetad/Coest). *Distribuição da Renda por Centis – estudo ampliado,
2017 a 2024*. Metadados em PDF e planilhas por ano, nacionais e por UF, uma por
ordenação. A edição do ano-calendário 2024 foi publicada em 30/03/2026.

**Links.**
[página do estudo](https://www.gov.br/receitafederal/pt-br/centrais-de-conteudo/publicacoes/estudos/distribuicao-da-renda/distribuicao-de-renda-por-centis-estudo-ampliado-2017-a-2023) ·
[metadados do ano-calendário 2024 (PDF)](https://www.gov.br/receitafederal/pt-br/centrais-de-conteudo/publicacoes/estudos/distribuicao-da-renda/distribuicao-de-renda-por-centis-estudo-ampliado-2017-a-2023/2024/metadados-centis-ac2024.pdf).
O título da página diz "2017 a 2024", mas o endereço termina em "2017-a-2023".

**Por que importa aqui.** É a fonte de todos os números de renda e imposto do
irpf-centis. Os arquivos usados, com data e SHA-256, estão no
[registro de proveniência](../docs/provenance.md).

## Dados e ano

Declarações do IRPF de cada ano-calendário, de 2017 a 2024, para o Brasil e
cada UF. A base é dinâmica por causa das retificações: a extração do
ano-calendário 2024 é de janeiro de 2026 (metadados, p. 10). Algumas edições
foram revistas depois de publicadas: os arquivos de 2022 têm versão de abril de
2025 e os de 2023, de novembro de 2025.

## Unidade e universo

"Contribuintes que entregaram declarações válidas (não canceladas) em
determinado ano-calendário, excluindo-se as declarações com valores
distorcidos" (metadados, p. 3). A variável de ordenação divide as declarações em
100 centis de mesmo tamanho; o último é aberto em 10 partes e a última dessas,
em outras 10 (p. 3). Os valores somam titular e dependentes. Na ordenação RB9,
declarações acima de R$ 100 milhões ficam de fora (p. 9).

## Definição de renda

Onze ordenações, de RTB a RB10 (metadados, p. 3–10). A RB4, conceito principal
do irpf-centis, é "RTB + Rendimentos Isentos + Rendimentos Sujeitos à
Tributação Exclusiva/Definitiva − Transferências Patrimoniais (doações e
heranças)" (p. 7). As demais estão no [glossário](../glossario.qmd#conceitos).

## Definição de imposto

A coluna "Imposto Devido" é descrita como a tabela progressiva aplicada à base
de cálculo, "líquido de deduções de incentivo e adicionado ao imposto devido
referente a rendimentos recebidos acumuladamente" (metadados, p. 5). O imposto
retido exclusivamente na fonte não está nas tabelas.

## Números conferidos (planilha nacional, ordenação RB4)

| Medida | 2022 | 2024 |
|---|---|---|
| Declarações | 40.569.713 | 41.676.499 |
| Soma da RB4 | R$ 4.743,95 bi | R$ 5.839,67 bi |
| Soma do imposto devido | R$ 277,17 bi | R$ 338,08 bi |
| Imposto devido ÷ RB4, 0,01% do topo (último grupo) | 1,35% | 0,86% |

Os totais de declarações e de RB4 coincidem com os dos
[Grandes Números do IRPF](rfb_grandes_numeros.md) nos dois anos.

## O que conferir contra o irpf-centis

- **Campo de imposto.** A soma nacional da coluna "Imposto Devido" é igual ao
  imposto devido dos Grandes Números **antes** das deduções de incentivo e
  **sem** o imposto sobre RRA, ao contrário do que diz o metadado. A diferença
  é pequena (cerca de 0,5% em 2024), mas o campo deve ser lido como imposto
  apurado na tabela progressiva do ajuste anual, tal como publicado.
- **2023.** Os rendimentos de aplicações financeiras e "outros" exclusivos
  saltam em 2023 com a atualização de bens no exterior e a tributação de fundos
  fechados da Lei 14.754/2023. O relatório da Fazenda sobre 2023 substituiu
  esses valores ([SPE/MF, 2025](fazenda_relatorio2025.md)); o irpf-centis usa
  o dado publicado.
- **Versão dos arquivos.** Estudos que leram as planilhas antes de uma revisão
  podem ter números um pouco diferentes para o mesmo ano.
- **2018 tem um erro na própria fonte.** O último grupo da planilha de 2018
  (3.181 declarações) traz R$ 759 bi de rendimentos de pessoa jurídica, R$ 948
  bi de RB4 e R$ 209,6 bi de imposto devido, com limite superior de
  R$ 320.000.008.402,81. Os [Grandes Números](rfb_grandes_numeros.md) do mesmo
  ano não contêm esses valores: lá, o total de rendimentos tributáveis é
  R$ 1.837,89 bi e o imposto devido, R$ 180,93 bi (Tabela 1), contra
  R$ 2.602,69 bi e R$ 391,90 bi somando os centis. O padrão é de uma ou poucas
  declarações com valor de preenchimento absurdo que o filtro não removeu.
- **Universo de 2017 a 2019.** Nesses anos, as planilhas por centis têm de 1,4 a
  2,7 milhões de declarações a mais que os Grandes Números (em 2022 e 2024 os
  dois coincidem). A causa provável são extrações em datas diferentes; a
  Receita não a documenta.

[Voltar a Fontes e literatura](index.qmd)
