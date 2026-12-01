---
title: "Blanchet, Fournier e Piketty (2022): curvas de Pareto generalizadas"
description: "Ficha de leitura: o método de interpolação para dados agrupados, o que ele garante e o erro que se espera com tabulações por faixas."
---

**Referências.**

- Blanchet, T., Fournier, J. & Piketty, T. (2022). Generalized Pareto curves:
  theory and applications. *Review of Income and Wealth*, 68(1), 263–288. DOI:
  [10.1111/roiw.12510](https://doi.org/10.1111/roiw.12510).
- Blanchet, T., Fournier, J. & Piketty, T. (2017). *Generalized Pareto curves:
  theory and applications*. WID.world Working Paper 2017/3.

**Links.**
[working paper no WID](https://wid.world/document/blanchet-t-fournier-j-piketty-t-generalized-pareto-curves-theory-applications-2017/) ·
[pacote gpinter (R)](https://github.com/world-inequality-database/gpinter) ·
[aplicativo gpinter](https://wid.world/gpinter/)

**Versão citada.** As páginas abaixo são do working paper (versão de 11 de
setembro de 2017). A correspondência com as páginas e tabelas do artigo
publicado não foi conferida.

## O que é o método

Para dados agrupados (limites de faixa e médias), define a **curva de Pareto
generalizada** b(p) = E[X | X > Q(p)] ÷ Q(p), o coeficiente de Pareto invertido
em cada posição p (p. 1). Numa distribuição de Pareto estrita, b é constante;
nos dados reais dos Estados Unidos e da França, b(p) tem forma de U e sobe no
topo (p. 8–9). O método interpola uma transformação da curva de Lorenz com
splines que passam por todos os pontos da tabulação e extrapola o último grupo
com uma distribuição de Pareto generalizada (seções 3.1 a 3.3).

## O que garante (p. 19, 33)

1. Usa toda a informação da tabulação e reproduz os quantis e as médias de
   entrada.
2. Gera densidade contínua, sem quebras nos limites das faixas.
3. Permite calcular limites para o erro e escolher as faixas de forma ótima.

## Números (Estados Unidos e França)

| Medida | Valor | Página |
|---|---|---|
| Erro relativo médio no top 5%, tabulação com p = 10, 50, 90 e 99% (EUA): Pareto generalizado / Pareto constante | 0,058% / 0,84% | p. 20 (Tabela I) |
| Erro ao extrapolar o top 1% a partir dos 10% e 5% (EUA): Pareto generalizado / Pareto constante | 0,78% / 5,2% | p. 24 (Tabela II) |
| Erro máximo nas participações do topo com 6 faixas bem posicionadas | 0,08% | p. 29 (Tabela IV) |
| Erro médio no top 0,1% com amostra aleatória de um milhão de observações | 8,57% | p. 30 (Tabela V) |

Com Pareto constante, o método usado por
[Medeiros, Souza e Castro](medeiros_souza_castro2015.md) e por
[Souza](souza2016.md), o topo tende a sair subestimado, porque o método ignora a
subida de b(p) (p. 25). O Brasil não está entre os testes do artigo;
[Morgan](morgan2017.md) aplica o método aos dados brasileiros.

## O que conferir contra o irpf-centis

- **Participações do topo.** As tabelas da Receita têm 118 grupos por ano, e os
  cortes de 1%, 0,1% e 0,01% das declarações são limites dos próprios grupos.
  Nesses cortes, as participações não dependem de interpolação.
- **Gini agrupado.** A curva de Lorenz em trapézios supõe igualdade dentro de
  cada grupo e dá o limite inferior do Gini. O viés se concentra no último
  grupo, aberto e muito desigual. Uma interpolação por Pareto generalizado com
  os mesmos limites e médias daria uma estimativa suave para comparar.
- **População.** As frações seriam das declarações; para comparar com séries
  sobre todos os adultos, seria preciso acrescentar quem não declara.

[Voltar a Fontes e literatura](index.qmd)
