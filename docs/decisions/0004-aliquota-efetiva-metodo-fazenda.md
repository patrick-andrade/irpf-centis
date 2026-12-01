# ADR 0004 — Alíquota efetiva pelo método da Fazenda

**Status:** aceito em 2026-12-01.

## Contexto

Até a versão 0.3, a alíquota efetiva média era só o imposto devido no ajuste anual dividido pela renda RB4 do grupo. A RB4 inclui os rendimentos de tributação exclusiva ou definitiva (13º, aplicações financeiras, ganhos de capital, JCP, PLR), mas o imposto retido sobre eles nunca entrava no numerador. Em 2024, isso dava 0,86% ao 0,01% do topo e 3,0% ao 1%.

O estudo da Secretaria de Política Econômica e da Secretaria de Política Fiscal sobre o PL 1.087/2025 usa as mesmas tabelas públicas de centis (RB4, 2022). Ele estima o imposto sobre os rendimentos exclusivos, soma-o ao do ajuste e divide pela renda bruta. Chega a 12% no centésimo 94 e a 5,67% no 0,01% do topo. Gobetti e Orair (2016, 2017) usam a mesma composição de numerador e denominador.

## Decisão

- **Medida principal (`effective_rate`):** o método da Fazenda. Imposto do ajuste mais imposto estimado sobre os rendimentos exclusivos, dividido pela RB4 acrescida desse imposto. As premissas de alíquota por componente ficam em `config/schema/tax-assumptions.csv`, e não no código.
- **Medida secundária (`effective_rate_corporate`):** soma o IRPJ e a CSLL atribuídos aos dividendos, com alíquota efetiva média de cerca de 17% sobre o lucro (Gobetti, 2025, TD 3142). É publicada com explicação, como leitura complementar.
- **Decomposição (`rate_adjustment_only`):** a medida antiga segue publicada, com esse nome, sem destaque.
- **Teste de conferência:** reproduz os valores publicados pela Fazenda para 2022, a partir de uma fixture com os grupos de 2022, Brasil, RB4.

## Consequências

- A alíquota do 0,01% do topo em 2024 passa de 0,86% para 4,4%. A do conjunto dos declarantes, de 5,8% para 7,4%. A leitura qualitativa não muda: a alíquota cresce até perto do centil 94 e cai no topo. O que muda é a magnitude, que agora é comparável à da literatura.
- A medida principal só é definida em RB2, RB3 e RB4, os conceitos que contêm os rendimentos exclusivos.
- A estimativa depende de premissas que a Receita não permite verificar por grupo. Em 2023, a Lei 14.754/2023 levou ganhos de vários anos para as aplicações financeiras e os outros exclusivos. Só para a alíquota, essas colunas são trocadas pelos valores de 2022 corrigidos, como no relatório da SPE de 2025. O teste de conferência reproduz os 4,6% publicados para o 0,01%.
- Quem cita valores da versão 0.3 precisa saber da troca. Ela está registrada no CHANGELOG.
