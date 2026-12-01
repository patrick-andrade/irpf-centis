---
title: "World Inequality Database: séries do Brasil"
description: "Ficha de leitura: participações do topo e Gini do Brasil no WID, em renda nacional (2015–2024) e renda fiscal (até 2015)."
---

**Referência.** World Inequality Database (2026). Brasil: participação na
renda e Gini, séries `sptinc992j`, `gptinc992j`, `sfiinc992j` e `gfiinc992j`.
Arquivo por país `WID_data_BR.csv`, versão de 24 de novembro de 2026,
consultado em 1º de dezembro de 2026.

**Links.**
[página do Brasil no WID](https://wid.world/country/brazil/) ·
[arquivo de dados](https://wid.world/bulk_download/WID_data_BR.csv) ·
[dicionário das variáveis](https://wid.world/bulk_download/WID_metadata_BR.csv) ·
[guia de método do WID](https://wid.world/methodology/)

## Variáveis

- `sptinc992j`: participação na **renda nacional** pré-tributação, adultos de
  20 anos ou mais, renda do casal dividida em partes iguais. Percentis
  `p99p100` (1%), `p99.9p100` (0,1%) e `p99.99p100` (0,01%).
- `gptinc992j`: Gini da mesma renda.
- `sfiinc992j` e `gfiinc992j`: participação e Gini da **renda fiscal**. Para o
  Brasil, só de 2001 a 2015; é a série de [Morgan (2017)](morgan2017.md).

A renda nacional inclui lucros retidos nas empresas, aluguéis imputados e
outros itens das contas nacionais que não aparecem em declaração nenhuma.

## Números

Renda nacional pré-tributação:

| Ano | 1% | 0,1% | 0,01% | Gini |
|---|---|---|---|---|
| 2017 | 25,86% | 12,70% | 9,17% | 0,685 |
| 2018 | 24,71% | 10,34% | 5,36% | 0,683 |
| 2019 | 24,93% | 12,16% | 6,09% | 0,672 |
| 2020 | 26,61% | 12,81% | 6,93% | 0,700 |
| 2021 | 26,74% | 13,27% | 7,50% | 0,704 |
| 2022 | 25,01% | 10,99% | 5,16% | 0,694 |
| 2023 | 26,15% | 11,50% | 5,34% | 0,692 |
| 2024 | 27,61% | 12,16% | 5,63% | 0,695 |

O valor de 2025 no arquivo é extrapolação (qualidade de dado 1) e não deve ser
usado. A série foi revista desde Morgan (2017): para 2015, o WID dá hoje 27,56%
ao 1% na renda nacional, contra 28,3% no texto de 2017.

Renda fiscal, últimos anos disponíveis: 1% com 23,02% em 2013 e 23,60% em 2015;
Gini de 0,623 e 0,627.

## O que conferir contra o irpf-centis

- **Nível não se compara.** Na renda nacional, o numerador inclui lucros
  retidos atribuídos ao topo e o denominador é toda a renda nacional. Os dois
  efeitos vão em direções opostas, e nenhum existe no irpf-centis.
- **Tendência se compara.** A direção das mudanças ano a ano no topo pode ser
  confrontada com a do irpf-centis.
- **Gini.** O Gini do WID cobre todos os adultos, inclusive os sem renda. O
  Gini entre declarantes do irpf-centis deve sair bem menor.
- **Método recente.** As séries a partir de 2016 vêm da atualização regional
  para a América Latina de De Rosa, Flores e Morgan (2022) e de Flores e
  Zúñiga-Cordero (2026), segundo o dicionário de variáveis.

[Voltar a Fontes e literatura](index.qmd)
