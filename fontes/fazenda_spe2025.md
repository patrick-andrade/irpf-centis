---
title: "SPE/MF (2025): estudo do PL 1.087/2025"
description: "Ficha de leitura: alíquota efetiva do IRPF por centésimo de declarantes em 2022, com imposto exclusivo estimado, no estudo da Fazenda sobre a reforma do imposto de renda."
---

**Referência.** Ministério da Fazenda, Secretaria de Política Econômica e
Subsecretaria de Política Fiscal (2025). *Impactos da reforma do Imposto sobre
a Renda das Pessoas Físicas proposta no PL 1.087/2025 na progressividade e na
desigualdade de renda*. Nota Técnica, Brasília, junho de 2025. 28 p.

**Links.**
[PDF no gov.br](https://www.gov.br/fazenda/pt-br/central-de-conteudo/publicacoes/conjuntura-economica/estudos-economicos/2025/estudo-spf-spe-pl-1087-2025-irpf.pdf) ·
[apresentação de lançamento](https://www.gov.br/fazenda/pt-br/central-de-conteudo/publicacoes/conjuntura-economica/estudos-economicos/2025/apresentacao-estudo-pl-1087-2025-irpf-versao-lancamento-estudo.pdf).
A cópia hospedada em reformatributaria.com é idêntica ao arquivo do gov.br.

**Por que importa aqui.** É a publicação oficial mais próxima do irpf-centis:
usa as mesmas tabelas por centis da Receita, ordenadas pela mesma renda (RB4), e
é a referência do método da taxa efetiva principal do estudo.

## Dados e ano

- Tabelas públicas da Receita "Distribuição da renda por centis", ordenação
  RB4, ano-calendário 2022, acessadas em 23/04/2025 (nota 5, p. 9). Os arquivos
  de 2022 foram corrigidos pela Receita em abril de 2025; o estudo pode ter
  usado a versão anterior.
- PNAD Contínua anual de 2022 (5ª visita), para a população adulta inteira.
- Simulação estática: as medidas "como se tivessem sido adotadas em 2022"
  (p. 7), sem resposta de comportamento.

## Unidade

Centésimos de declarantes, com médias por grupo; o 1% do topo é aberto em
milésimos e o 0,1% em dez partes (p. 15–16). São 40,6 milhões de declarantes
(p. 8). Na junção com a PNAD, 130,7 milhões de adultos com rendimento (p. 13–14).

## Definição de renda

Parte da RB4, "renda total declarada [...] excluídas apenas as transferências
patrimoniais (doações e herança)" (p. 10), e estima a **renda bruta** antes do
imposto:

1. 13º salário: alíquota do grupo = imposto devido ÷ base de cálculo; o 13º é
   levado ao bruto dividindo por (1 − alíquota).
2. Aplicações financeiras, ganhos de capital, renda variável, JCP e outros
   rendimentos exclusivos: imposto de 15%, "como em Gobetti (2025)". O texto não
   diz se os 15% incidem sobre o valor declarado (líquido) ou sobre o bruto
   reconstituído.
3. PLR: tabela exclusiva da PLR, supondo um em cada oito contribuintes do grupo
   com PLR.

Os rendimentos recebidos acumuladamente (RRA) não entram na imputação. Lucros e
dividendos e os demais isentos ficam na renda.

## Definição de imposto e fórmula da taxa efetiva

O estudo divide "o imposto devido pelos contribuintes, tanto aquele devido no
ajuste anual quanto aquele incidente sobre rendimentos sujeitos à tributação
exclusiva ou definitiva, pela renda total declarada bruta estimada" (p. 15):

```
taxa = (imposto devido no ajuste + imposto exclusivo estimado)
       ÷ (RB4 + ajuste ao bruto dos exclusivos)
```

No cenário com a reforma, soma-se ao numerador o imposto mínimo calculado pela
Receita (p. 11). A isenção até R$ 5 mil foi calculada na ordenação RTB e
transposta centil a centil para a RB4 (p. 11–12).

## Números (2022)

Páginas do PDF; a numeração impressa coincide.

| Medida | Valor | Página |
|---|---|---|
| Taxa efetiva máxima, no centésimo 94 (renda média mensal de R$ 23.229,03) | 12% | p. 4, 15 |
| Taxa efetiva "a partir dos 0,7% declarantes mais ricos" (o grupo 99,3–99,4%; ver nota abaixo) | 8,54% | p. 15 |
| Taxa efetiva do 0,01% mais rico (renda média mensal de R$ 5.251.235,86) | 5,67% | p. 4, 15 |
| Taxa efetiva do 0,7% do topo com a reforma | 8,25% a 9,14% | p. 4–5, 16 |
| Participação na renda: 10% / 1% / 0,1% mais ricos das declarações | 51,6% / 23,8% / 11,9% | p. 8 (Tabela 1) |
| Participação dos 50% de baixo das declarações | 14,1% | p. 8 (Tabela 1) |
| Gini entre declarantes: renda bruta / depois do IRPF atual | 0,6062 / 0,5913 | p. 19 (Tabela 2) |
| Gini da população adulta (DIRPF + PNAD), situação atual | 0,6185 | p. 25 (Tabela 5) |
| Índice de Kakwani do IRPF atual | 0,185 | p. 22 (Tabela 3) |
| Contribuintes afetados pelo imposto mínimo, citando a Receita | 141,4 mil | p. 15–16 |

**Sobre os 8,54%.** A frase pode ser lida como a média do 0,7% mais rico. Com a
mesma fórmula aplicada às mesmas tabelas, a taxa do grupo 99,3–99,4% fica perto
de 8,4%, e a média de todo o 0,7% mais rico, perto de 6,4% (conta nossa). O
número do estudo é, portanto, a taxa onde o estrato começa, a partir da qual ela
cai até 5,67% no 0,01%.

O estudo não traz a arrecadação do imposto mínimo, o custo da isenção nem o
número de pessoas acima de R$ 600 mil por ano. Esses números estão nas notas
da Receita: [Nota Cetad nº 023/2025](cetad_nota023_2025.md) e
[Nota Cetad nº 134/2025](cetad_nota134_2025.md).

## Teses e conclusões

- **O IRPF é regressivo no topo:** contribuintes mais ricos pagam alíquotas
  efetivas menores que os de renda menor (p. 4). A curva de concentração do
  imposto fica acima da curva da renda a partir do centésimo 98 (p. 21).
- **A causa é a isenção de lucros e dividendos e de retornos de muitos ativos
  de capital**, que cria assimetria entre a tributação do trabalho e a do
  capital (p. 6, 26).
- **Entre os declarantes, a reforma melhora todas as medidas:** o Gini depois
  do imposto passa de 0,5913 para 0,5876 e o índice de Kakwani, de 0,185 para
  0,233 (p. 19, 22).
- **A isenção até R$ 5 mil, sozinha, piora a distribuição da população
  adulta** (Gini de 0,6185 para 0,6192), porque beneficia o meio da
  distribuição e a base já não paga IRPF; só o pacote com a tributação mínima
  melhora o resultado (p. 5, 24–25).
- **Mesmo com a tributação mínima, a taxa do topo fica abaixo de 10%**, porque
  a base do imposto mínimo exclui parte da renda bruta (p. 16–17).

## O que conferir contra o irpf-centis

| Item | Estudo da SPE | irpf-centis |
|---|---|---|
| Base | Centis da Receita, RB4 | Centis da Receita, RB4 |
| Doações e heranças | Fora | Fora |
| Lucros, dividendos e outros isentos | Dentro | Dentro |
| Taxa efetiva | Imposto do ajuste + imposto exclusivo estimado, sobre a RB4 levada ao bruto | Ver a [metodologia](../docs/methodology.md) |

- **A fórmula pesa mais que o dado.** Na planilha oficial de 2022, só o
  imposto devido no ajuste dividido pela RB4 dá 1,35% no 0,01% do topo, contra
  5,67% no estudo, com os mesmos dados. No topo, a maior parte do imposto é
  retida na fonte sobre rendimentos de tributação exclusiva, que o imposto do
  ajuste não contém. Qualquer comparação de taxa efetiva precisa dizer qual
  numerador e qual denominador usa.
- **Participações.** O 1% mais rico do estudo (23,8%) é o 1% das declarações,
  o mesmo grupo do irpf-centis. A diferença esperada vem só do ajuste ao bruto,
  que aumenta a renda do topo.
- **Gini.** O Gini entre declarantes do estudo (0,6062) é sobre o mesmo
  universo do Gini agrupado do irpf-centis, com renda bruta estimada.

[Voltar a Fontes e literatura](index.qmd)
