# Changelog

Todas as alterações relevantes deste projeto serão documentadas neste arquivo.

O formato segue *Keep a Changelog* e as versões públicas usarão versionamento baseado no ano da edição dos dados.

## [Não publicado]

### Página inicial com seis achados

- **Quatro achados novos na página inicial**, cada um com número de impacto, gráfico anotado e link para a página Explorar:
  - a concentração: o 1% do topo declara 25% da renda e a metade de baixo, 14%;
  - a alíquota do 0,01% de 2017 a 2024, que cai enquanto a do centil 50 sobe;
  - a carga do sócio do Simples comparada à do assalariado com a mesma renda;
  - os bens e direitos do 1% de maior renda.

  Os dois achados que já existiam, a curva da alíquota e a renda isenta, continuam na página.
- **"Como sabemos"** substitui os blocos de leitura, termos e fontes do fim da página. A seção reúne universo, método, confronto com a literatura e citação.
- **Sumário executivo** com os mesmos achados da página inicial: entram a alíquota do pico e do topo e a variação desde 2017, e sai o índice de Wolfson. O `_freeze` do sumário foi regerado. A tabela de grupos de rendimento ainda mostrava a tributação exclusiva anterior à correção do parser, R$ 597,4 bi em 2024, e agora mostra R$ 633,3 bi.
- **Explorar, visão geral:** novo cartão de pergunta para a página Sócios do Simples.

### Sócios do Simples

- **Página Explorar "Sócios do Simples"** (`explorar/simples.html`): parcela dos rendimentos de sócio ou titular do Simples na renda por posição na distribuição (ano escolhido e 2017, Brasil e UFs), declarações que recebem e concentração pela ordenação RB9, carga sobre a renda comparada ao assalariado e ao grupo da RB4 de mesma renda, composição da renda dos centis 90 a 99 e comparação entre UFs.
- **Seção no relatório** ("Rendimentos do Simples e a renda do meio-alto"), com duas figuras novas, e métodos no apêndice técnico, com o confronto com Gobetti (2024, 2025) para 2022.
- **Contratos novos:** `config/schema/simples-premissas.csv` (IRPJ e CSLL atribuídos e limiares) e `config/schema/irpf-tabela-anual.csv` (tabela anual do ajuste e teto do INSS, 2017–2024).
- **Correção:** a coluna "Rendimentos recebidos acumuladamente" era lida como `rank_cumulative`, porque o padrão `acumulad` casava antes. Ela agora chega aos componentes como `accumulated_income`.

### Alíquota efetiva pelo método da Fazenda

**Os valores publicados mudam.** A decisão está na [ADR 0004](docs/decisions/0004-aliquota-efetiva-metodo-fazenda.md).

- **Medida principal.** Até a versão 0.3, a alíquota efetiva dividia só o imposto do ajuste anual pela renda RB4, e a RB4 inclui rendimentos de tributação exclusiva cujo imposto ficava de fora do numerador. A alíquota agora soma o imposto estimado sobre esses rendimentos e divide pela renda bruta, como no estudo da Secretaria de Política Econômica sobre o PL 1.087/2025. O projeto reproduz o valor publicado para 2022 (5,67% no 0,01% do topo).
- **Valores de 2024 com a nova medida:**

  | Grupo | Até a versão 0.3 | Agora |
  |---|---|---|
  | 0,01% do topo | 0,86% | 4,4% |
  | 1% do topo | 3,0% | 5,9% |
  | Todos os declarantes | 5,8% | 7,4% |
- **Medida complementar com IRPJ/CSLL** atribuídos aos dividendos, com cerca de 17% sobre o lucro, e a medida antiga como decomposição. As três estão na página Rendimentos, com seletor, e no novo CSV `irpf-centis-aliquota-efetiva-por-grupo.csv`.
- **Premissas como dado**, em `config/schema/tax-assumptions.csv` e `config/schema/plr-table.csv`.
- **2023 ajustado como na SPE.** A Lei 14.754/2023 levou ganhos de vários anos para as aplicações financeiras e os outros exclusivos de 2023. Só para a alíquota, essas colunas são trocadas pelos valores de 2022 corrigidos, como no relatório da SPE de 2025. O 0,01% de 2023 fica em 4,6%, o valor publicado; sem o ajuste, seriam 9,3%. A regra está em `config/schema/tax-year-adjustments.csv`.
- **Gráficos da alíquota sem os 10 primeiros centis**, como no mesmo relatório: são grupos de renda quase nula em que o imposto estimado sobre aplicações dá alíquotas altas e sem sentido. Os valores continuam na tabela e nos dados.
- **Novas limitações:** as premissas de alíquota (23) e o ajuste de 2023 (24).

### Página inicial narrativa e identidade "Manchete em verde"

- **A página inicial conta os achados.** Cada achado ocupa uma tela, com o número de impacto, um título que completa a frase do número, um gráfico com chamadas e o link para a página Explorar correspondente. Os dois primeiros:
  - a alíquota efetiva sobe até perto do topo e cai dentro dele;
  - no 0,01% do topo, a maior parte da renda é isenta, e quase metade são lucros e dividendos.
  
  Os números do texto saem dos mesmos dados dos gráficos.
- **Composição da renda por centil** em `explorar/dados/achados.json` (`R/achados.R`, alvo `site_achados`): parcela tributável na tabela, de tributação exclusiva, de lucros e dividendos e de outros isentos em cada grupo, Brasil, RB4.
- **Nova identidade visual**, escolhida num protótipo com três direções. Os títulos e o texto usam Archivo, com o eixo de largura (servida pelo Google Fonts). A tinta é ardósia (#1C2126), os cinzas são frios e há um acento só, o verde-floresta (#0B6B4F, 6,5:1), que nos achados marca o que é isento. A condensada dos títulos sai do site; os PDFs continuam em Noto.

### Fontes e literatura

- **Página `fontes/`** com bibliografia anotada por tema (dados oficiais, concentração no topo, taxa efetiva e progressividade, métodos para dados agrupados) e uma ficha de leitura por publicação: definição de renda e de imposto, dados e ano, fórmulas e números com a página.
- **Confronto com a literatura:** valores publicados pela Receita, pela Fazenda, por Gobetti e Orair, Medeiros, Souza e Castro, Souza, Morgan e o WID, lidos de `config/schema/literature-benchmarks.csv`, ao lado da coluna com o valor do estudo.
- **Bibliografia ampliada** no `references.bib` e no `references.csv`, com as mesmas chaves. O glossário aponta para a nova página.

### Camada visual em Quarto + OJS

A decisão e as medições estão na [ADR 0002](docs/decisions/0002-camada-visual-quarto-ojs.md).

- **Páginas Explorar no lugar do painel shinylive.** Visão geral, Evolução, Topos, Rendimentos, Bens, Dívidas, Estados e Dados agora são páginas do próprio site, em OJS com Observable Plot. O primeiro gráfico da Evolução sai em ~0,5 s na primeira visita, contra 22,1 s do painel (Edge headless, servidor local). Todos os recursos do painel foram mantidos:
  - link da visão e ano e geografia comuns entre as páginas;
  - até três geografias e série sem o top 0,01%;
  - leitura de valores por ponteiro e por teclado;
  - Gráfico | Tabela e CSV em pt-BR;
  - ajuda "?" e glossário;
  - notas de 2018 por geografia.
- **Links antigos continuam valendo.** `app/?aba=…` redireciona para a página correspondente, com os mesmos parâmetros.
- **Glossário** (`glossario.html`) gerado dos contratos, com um endereço por conceito e por indicador. As ajudas das páginas apontam para ele.
- **Figuras dos relatórios** desenhadas pelo mesmo módulo das páginas, renderizadas no Node:
  - no PDF, o texto dos gráficos passa a ser texto, em Noto Sans;
  - o relatório caiu de 479 KB para 202 KB e o sumário de 171 KB para 87 KB;
  - os ticks com passo 0,025 deixam de sair com duas casas ("0,53" para 0,525).
- **Dados do site** (`explorar/dados/`) gerados pelo pipeline (`write_site_data()`), em JSON por página e por geografia. Cálculos e textos com número continuam em R e testados lá.
- **Testes:**
  - `node --test` para o módulo JavaScript;
  - fixtures de formatação compartilhadas entre R e JS;
  - fumaça em navegador com axe-core, checagem de links e redirecionamento.
- **Publicação:** o CI ganha os jobs `js` e `site`. O deploy não instala R, só repete o render, com o Quarto fixado em 1.9.38.
- **Removidos:**
  - `app/`, `R/viz.R` e as funções `plot_*`;
  - `scripts/export-app.R`, `scripts/benchmark-app.R` e o `Dockerfile`;
  - ggplot2, shiny, bsicons, shinylive e httpuv saem do `renv.lock`, com 17 dependências exclusivas deles;
  - bslib e callr saem do `DESCRIPTION`, mas seguem no `renv.lock` como dependências do rmarkdown e do targets.

  A tag `ultimo-shinylive` marca o último commit com o painel.

### Corrigido

- Fórmula de Foster–Wolfson: o fator média/mediana agora multiplica toda a expressão. Em Brasil–RB4, 2024, o valor passa de 0,92206242 para 0,47504184; a [comparação integral](docs/revisao-2026/resultados.md) registra os campos afetados. O DOI da 0.3.0 arquiva o cálculo anterior.
- Participações de topo e base da série patrimonial direta ficam ausentes quando o corte atravessa um grupo divulgado, sem presumir uma distribuição dentro dele. O Gini patrimonial permanece igual.
- Downloads de fontes conhecidas agora comparam SHA-256 antes de substituir arquivo ou manifesto. Gates detectam ano inteiro ausente, códigos de grupo incorretos e valores não finitos.
- Bundle do painel preserva ausência quando todos os componentes de um grupo estiverem ausentes, em vez de convertê-la em zero.

- Sumário executivo escrevia os achados com ponto decimal ("19.8%", "0.577") e dizia "diminuiu" quando os dois valores eram iguais; passa a usar os formatadores pt-BR das tabelas. Tabelas de rendimento mostram "3,1 tri" em vez de treze dígitos.
- O relatório dizia que 2018 aparecia destacado em todas as séries nacionais, mas nenhum gráfico o marcava. As séries de renda passam a sombrear o ano; a série patrimonial de ordenação direta, de outro estudo, não.
- O deploy não empacotava ggplot2, dplyr, scales, bsicons e viridisLite: o job só instalava o shinylive, e o navegador baixava esses pacotes em tempo de execução, sem versão fixa. Agora são instalados antes do export, que falha se algum faltar.
- No celular (375 px), relatório, sumário executivo, metodologia e limitações rolavam na horizontal. As tabelas em markdown ficavam fora da caixa rolável e um caminho em código não quebrava. Cada tabela agora rola dentro de uma região própria, focável pelo teclado e nomeada pela legenda ou, sem legenda, pelo título da seção.
- Nos relatórios, os rótulos "Autor" e "Data de publicação" ficavam abaixo do contraste mínimo e os links de citação não se distinguiam do texto; agora passam no axe (WCAG 2.1 AA). O checkbox dos filtros do Explorar ganha borda visível e fica na linha do rótulo.

### Adicionado

- **Painel com link da visão.** Ano e geografia são comuns às abas e a visão vai para a URL (aba, ano, geografia e filtros da aba), com botão "Copiar link desta visão".
- **Evolução** compara até três geografias e mostra a série sem o top 0,01% (`metrics_sem_topo`, calculada no pipeline pela mesma função do relatório). A nota diz em quais geografias 2018 destoa.
- **Valores sob o cursor** (ou toque) em todas as séries e curvas, sem pacote novo; no Gini, a leitura traz o limite superior de Gastwirth.
- **Topos da renda** ganha a série histórica dos grupos e a variação anual nas caixas.
- **Visão geral** abre com cinco perguntas respondidas com números do bundle, cada uma levando à aba que a aprofunda.
- "Gráfico | Tabela" em Evolução e Topos; "Baixar dados (CSV)" da seleção atual em pt-BR (";", vírgula decimal, BOM para o Excel).
- Estados: ordenação por valor, nome ou região e siglas no mapa (`state_labels`).
- Ajuda "?" nos títulos das caixas de valor e definição de uma linha sob o indicador e o conceito escolhidos, com o texto de `indicators.csv`.
- Página de abertura do painel em português, com título, descrição e aviso de carregamento que explica a espera da primeira visita.
- Menu "Método" no site, que passa a publicar o dicionário de dados e a proveniência.

### Alterado

- **Nova identidade visual.** Tinta quase preta, cinzas neutros e um acento só, o índigo da ponta escura da rampa de cores dos gráficos, no lugar do azul de destaque. Títulos em Noto Sans Display Condensed Bold, no site e nos PDFs. Filetes no lugar de cartões, sombras e faixas coloridas; tabelas com filetes no topo, sob o cabeçalho e no fim. As paletas dos dados não mudam.
- Revisão de fontes, método, apresentação e documentação de reprodução. O guia de contribuição foi simplificado para o escopo de uma análise de economia aplicada.
- **Primeira carga do painel mais leve:** fontes em woff2 com subconjunto latino (149 KB contra 1,65 MB de TTF embutidos em base64 no `app.json`); `readr` e sete dependências saem do painel; o bundle deixa de levar a decomposição de Theil e a série patrimonial bruta, que nenhuma aba lia.
- A publicação passa a depender do CI aprovado no `main` e publica o commit testado.
- Seletor de geografia igual em todas as abas: Brasil, UFs pelo nome, Exterior.
- O quadro "Conceitos e indicadores" vem recolhido no fim de cada aba.

## [0.3.0] — 2026-08-21

Revisão de visualização e comunicação, com duas correções de dados encontradas
pelo caminho, e a separação entre o que é público e o que é interno levada até
o README, a licença e os metadados de citação.

Primeira versão registrada com DOI.

### Adicionado

- **Arquivos de comunidade recomendados pelo GitHub:** `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md` (Contributor Covenant 2.1), `SECURITY.md` com canal privado de denúncia, três modelos de issue (`.github/ISSUE_TEMPLATE/`) e modelo de pull request. O repositório passa a completar o perfil de comunidade do GitHub.

### Alterado

- **README reescrito para leitor de fora.** Passa a abrir pelo que o estudo mede e onde vê-lo, com tabela dos produtos publicados, e sai de cena o painel de estado do desenvolvimento: gate de publicação e revisão humana pendente, aviso da existência de documentação interna, a instrução de push do mantenedor, a opção de espelho em CDN e a política de segredos de CI.
- **Fase declarada e instruções de execução retiradas.** O README ganha a seção "Estado do projeto", que marca o beta público da versão e avisa que indicadores podem ser recalculados entre versões. A seção "Reproduzir localmente" sai por inteiro — pré-requisitos, comandos e fluxo de dados —, substituída por "Como está construído", que descreve a arquitetura sem ensinar a executá-la. `CONTRIBUTING.md` e o modelo de PR passam a pedir issue antes de código, e a combinação da execução local acontece por ali.
- **Licença dos textos, dicionários de esquema e dados curados passa de CC BY 4.0 para CC BY-SA 4.0.** Reuso segue permitido, inclusive comercial, mas derivados precisam carregar a mesma licença. A mudança vale das versões seguintes em diante e não retroage sobre cópias distribuídas sob os termos anteriores; a nota está em `LICENSE-docs.md`. O código continua sob MIT.
- `CITATION.cff` ganha resumo, palavras-chave ampliadas e ponteiro para a licença dos textos, preparando o registro de precedência com DOI.
- Mensagens e comentários voltados ao usuário deixam de narrar o processo interno de publicação (`scripts/run.R`, `R/outputs.R`, `.gitignore`).

### Corrigido

- **Campos deslocados em 2017–2021.** Nos arquivos monolíticos, o cabeçalho traz um rótulo a mais que as colunas de dados: "Rendimentos recebidos de Pessoa Física/Exterior — Aluguéis" aparece repetido em duas colunas vizinhas e a última coluna rotulada ("Quantidade de Dependentes") não tem dados. A partir da duplicata, cada coluna de dados recebia o rótulo da coluna seguinte. O efeito publicado: "Imposto Devido" lia os valores de "Imóveis", e a alíquota efetiva média de 2017–2021 saía entre 97% e 123% no relatório, com máximo de 270.697.056% nos dados curados. Corrigido em `read_receita_sheet()`, que detecta o rótulo órfão e realinha. As alíquotas nacionais passam a 5,96%, 6,02%, 6,03% e 5,71% em 2017, 2019, 2020 e 2021, coerentes com 5,84%, 5,62% e 5,79% em 2022–2024. `distribution_bins` não era afetado — Gini, participações de topo e demais indicadores de desigualdade estavam corretos.
- **Campos de bens e direitos sem mapeamento em 2017–2022.** A anotação de unidade (`[R$ milhões]`, `[R$]`) entrava no texto do cabeçalho e derrubava os padrões ancorados de `fields.csv`, que só funcionavam no layout de 2024 por reconhecimento posicional. `assets_real_estate`, `assets_movable`, `assets_financial`, `assets_other` e `assets_total` ficavam como `unmapped_*` em seis dos oito anos, deixando a aba "Bens e dívidas" e a seção patrimonial do relatório sem dados fora de 2023–2024. A unidade passa a ser descartada antes da resolução do campo.
- Alíquota efetiva só é publicada quando o conceito de renda do ranking contém a renda tributada. Em RB5, RB9 e RB10 um grupo pode ter renda do conceito próxima de zero e ainda dever imposto sobre rendimentos fora dele; a razão agora fica `NA` em vez de produzir milhares por cento. `tax_due` e `rank_sum` seguem íntegros.
- Sufixos monetários do painel em português: `scales::cut_short_scale()` escrevia "R$ 500B", que em português não é quinhentos bilhões.
- Mapa por UF em escala de classes com limites declarados, no lugar da escala contínua — com Wolfson variando de 0,35 a 4,50 entre estados, a escala contínua colapsava o contraste das outras 26 UFs para acomodar uma.
- UFs identificadas por nome no relatório e no painel, não por sigla.

### Adicionado

- **Glossário por contrato.** `config/schema/indicators.csv` define cada indicador exibido — rótulo, definição, leitura, faixa, nota metodológica de cálculo com dados agrupados e chaves bibliográficas — e `config/schema/references.csv` projeta `reports/references.bib` num formato que o painel renderiza sem pandoc. `config/schema/rankings.csv` ganha `formula` e `reference_keys`. `test-glossary.R` falha se o seletor do painel, os contratos e a bibliografia divergirem.
- **Quadro "Conceitos e indicadores" na base de cada aba do painel**, montado a partir desses contratos. Em Evolução ele acompanha a seleção e traz a tabela dos onze conceitos de renda; nas demais abas explica os termos daquela leitura. Fica depois dos gráficos, para não empurrar a visualização para fora da primeira tela.
- **Aparato de rodapé padronizado** (`bloco_rodape()`): nota, observação e fonte, nesta ordem, colado ao conteúdo que qualifica. Substitui as notas soltas espalhadas pelos módulos.
- **Contagem de declarações por trás das participações de topo.** Nova tabela `top_group_counts` soma as folhas disjuntas acima de cada limiar e registra declarações, declarações conjuntas e dependentes. A aba "Topos da renda" passa a dizer, por exemplo, que em 2024 o top 0,01% no Brasil reúne 4.167 declarações, das quais 770 conjuntas, e 3.433 dependentes. Declarações conjuntas só existem na fonte a partir de 2023; nos anos anteriores o painel diz que o campo não é divulgado, em vez de exibir zero.
- **Aba "Bens e dívidas" separada em "Bens" e "Dívidas"**, sob o menu "Patrimônio e dívidas" da barra de navegação. Bens reúne a composição do patrimônio declarado, o patrimônio médio por posição na distribuição de renda e a série de ordenação direta nacional. Dívidas traz a dívida média por posição e a razão dívida/renda, com detalhe ordinal do topo em ambos.
- **`wealth_by_bin`**: bens e dívidas por grupo disjunto de RB4, com participação de cada grupo nos estoques e a razão dívida/renda. A razão fica `NA` onde a renda declarada do grupo é nula — 814 de 27.376 grupos —, pelo mesmo critério da alíquota efetiva. O total de bens é a soma das quatro famílias divulgadas, porque o consolidado só existe de 2022 em diante; onde os dois existem, o novo gate `asset_total_identity` confere um contra o outro. Gates novos também para razão negativa e para o aninhamento das contagens de topo.
- **Aba "Metodologia e dados" reformada**: universo, tabela dos conceitos de renda, ficha de cada indicador com a nota de cálculo agrupado e as referências, descrição do pipeline de dados curados com as decisões que ele não negocia, lista bibliográfica completa com DOI e links para o repositório, o site e as fontes oficiais. Downloads passam a incluir bens e dívidas por grupo, contagens de topo e o próprio glossário.

### Alterado

- O bundle do painel vai de 1,1 MB a 2,3 MB, pelas duas tabelas novas. Só as colunas que alguma aba desenha entram; a tabela completa fica em `data/processed/wealth-by-bin.parquet`. Primeira resposta local medida em 3,6 s, dentro do limite de 5 s.
- `docs/methodology.md` ganha a tabela dos conceitos de renda, as seções de endividamento e de contagens de topo, e a descrição do pipeline. `docs/limitations.md` ganha os itens 15 e 16.

### Adicionado

- `R/viz.R`: camada de visualização compartilhada entre relatórios e painel — tema, escalas com domínio declarado, paleta acessível e anotação. Sincronizada para `app/R/viz.R` por `sync_app_viz()`, com teste que falha se as duas divergirem e teste que barra pacote fora do conjunto disponível em WebAssembly.
- Escalas com faixa declarada em vez de ajuste automático ao dado. Índices ganham amplitude mínima (0,15 para Gini de renda) e âncoras redondas; participações e alíquotas partem sempre do zero; primeira e última quebra coincidem com os limites do eixo. O Gini patrimonial passa a usar âncora fixa de 0,70 a 1,00: em dezesseis anos a série varia menos de 0,03, e a escala anterior transformava essa estabilidade em penhasco. Segue Correll, Bertini & Franconeri (CHI 2020), que mediram que indicar o truncamento não desfaz o exagero percebido.
- Detalhe do topo da distribuição em eixo ordinal de largura igual, no relatório e no painel. Os 20 grupos disjuntos do topo ocupavam 2% da largura em escala de percentil, comprimindo num penhasco de dois pixels o achado mais noticiável do estudo: em 2024 a alíquota efetiva sobe até 9,9% no percentil 90 e cai para 0,86% no 0,01% mais rico.
- Gráfico de sensibilidade ao grupo 120, com a série calculada com e sem o top 0,01%.
- Portões de plausibilidade dos indicadores derivados (`R/validation.R`): alíquota efetiva fora de [0, 1] e Gini/Atkinson fora de [0, 1] reprovam a construção; cobertura da alíquota, Wolfson > 1, Palma > 50 e saltos anuais de Gini viram avisos registrados em `quality-checks.csv`. Um segundo alvo `derived_quality_gate` barra a escrita dos produtos.
- Títulos-mensagem e texto alternativo (`fig-alt`) em todas as figuras dos relatórios.
- Rótulos diretos no fim das linhas, com separação automática, no lugar de legendas em ordem alfabética que não coincidiam com a ordem vertical das séries.
- Variação contra o ano anterior nos cartões da visão geral do painel.

### Alterado

- Rampa sequencial para séries aninhadas (RTB ⊂ RB3 ⊂ RB4; Top 10% ⊃ Top 1% ⊃ Top 0,1%), que a paleta qualitativa anterior desordenava, e Okabe-Ito para categorias sem ordem. O mesmo `#F2A900` era "RB3" num gráfico e "ponto de destaque" em outro; `#005A9C` e `#6A1B9A` convergem sob deuteranopia e eram justamente os extremos da comparação de conceitos.
- Grades menores removidas e grade maior restrita ao eixo da medida.
- RB5 sai da comparação de conceitos do relatório: com o top 1% acima de 65%, comprimia a variação de RTB, RB3 e RB4.
- Wolfson e Palma rotulados como instáveis no seletor do painel; a visão geral mostra a participação do top 0,1% no lugar do Wolfson.
- Ano-calendário 2018 documentado como não comparável em `docs/limitations.md`, após conferência célula a célula contra o arquivo oficial: o grupo 120 traz soma de R$ 948,3 bilhões e média de R$ 298,1 milhões por declaração, contra R$ 115,5 bilhões e R$ 37,9 milhões em 2017. Os valores são os publicados pela Receita e foram preservados.

## [0.2.0] — 2026-08-20

Rodada de revisão técnica e primeira publicação estática.

### Corrigido

- Filtro geográfico inoperante nos gráficos "nacionais" dos relatórios (`plot_metric_evolution`/`plot_top_shares` misturavam as 29 geografias por captura na máscara de dados do `dplyr::filter`).
- Três abas do painel (Rendimentos, Bens e dívidas, Estados) falhavam em silêncio sem dados; agora exibem o cartão padrão de dados ausentes.
- Linha da aba "Evolução" nunca era desenhada (estética `text` fragmentava os grupos do `geom_line`).
- Cinco das sete abas do painel abriam com os filtros vazios no navegador: a UI de cada aba era montada por `renderUI` e as saídas de abas ocultas ficam suspensas, então os `updateSelectInput` da inicialização chegavam antes de os selects existirem e se perdiam. A UI dos módulos passa a entrar direto no navbar, com teste de regressão sobre o HTML inicial do painel.
- Todos os gráficos do painel abriam com altura zero e o `renderPlot` abortava com `invalid 'height' argument`: com `fillable = TRUE` no `page_navbar` cada aba vira contêiner de preenchimento e anula a altura declarada dos `plotOutput`. Medido no navegador sobre o HTML da UI: as sete saídas ficam com altura 0 nesse modo e com a altura declarada (520/440/360px) sem ele.
- Tabela de UFs do painel formatada em português; saía com `0.48` e `105148.00`.
- Deflatores IPCA ausentes deixavam todos os valores reais `NA` silenciosamente; o pipeline agora aborta com orientação.
- `quality_gate` passou a bloquear de fato a escrita de `data/processed/` e do bundle do painel no grafo do `targets`.
- Fronteira de ponto flutuante nas participações de topo (top 0,01%) protegida por tolerância numérica.
- `Dockerfile` mínimo e correto (não copia mais 179 MB de dados desnecessários); documentado como seguro de migração.
- ~1.600 avisos de deprecação do tidyselect (`.data$` em `select`/`pull`/`pivot_longer`) eliminados.
- Bundle do painel não transporta mais um `distribution_bins` vazio nem dependência espúria de rebuild.
- Formatação numérica em português nos relatórios e no painel: `scales` usava as convenções do inglês e imprimia `R$ 154,061` (lido como cento e cinquenta e quatro reais) onde o valor é `R$ 154.061`; milhar passa a usar ponto e decimal, vírgula, também nos eixos dos gráficos e nos cartões do painel.

### Adicionado

- Alíquota efetiva média por grupo da distribuição (`R/taxation.R`, `effective-tax.parquet`), com curvas no relatório e no painel.
- Limites inferior e superior do Gini com dados agrupados (Gastwirth 1972): colunas `gini_lower_bound`/`gini_upper_bound`.
- Atkinson ε = 1 (média geométrica ponderada), antes retornava `NA`.
- Métricas monetárias em reais de 2024 (`income_total_real`, `income_mean_real`) e rótulos "R$ de 2024" em relatórios e painel.
- Seção "Robustez" do relatório implementada com comparação RTB/RB3/RB4/RB5 (antes era um esboço em tempo futuro).
- Bibliografia acadêmica (Atkinson, Theil, Gastwirth, Wolfson, Esteban–Ray, Palma, Cowell, Blanchet–Fournier–Piketty, DINA/WID, Medeiros–Souza–Castro, Souza, Morgan, Gobetti–Orair) citada no apêndice técnico.
- Suíte de testes ampliada de 11 para ~40 blocos (~150 expectativas): parser XLSX nos dois layouts com fixtures sintéticos, normalização de unidades, série patrimonial, tributação, helpers de relatório (regressão do filtro geográfico) e módulos do painel via `shiny::testServer`.
- Site Quarto (`type: website`) com landing page e navbar; painel exportado para WebAssembly (shinylive) em `output/site/app`.
- Workflow `deploy-pages.yml`: publicação automática no GitHub Pages a partir do `_freeze/` committed, sem dados no CI.
- Comando `run.cmd site` (render + export do painel).

### Alterado

- Contrato do bundle do painel: `state_geometry` (sf) → `state_polygons` (tibble achatado); mapa por `geom_polygon` — o painel ficou 100% livre de `sf` e compatível com webR.
- Métricas calculadas sobre o contrato deflacionado (índices adimensionais inalterados).
- Metadados públicos: autoria real, licenças MIT + CC BY 4.0, `CITATION.cff` com repositório e site, `public_repository: true`.
- `DESCRIPTION` enxugado (removidos leaflet, plotly, gt, reactable, shinyvalidate, shinytest2, styler, rsconnect, glue não usados); adicionados `shinylive` e `writexl`; `renv.lock` re-snapshotado.

### Removido

- Código morto: `validate_manifest_files`, `empty_wealth_ranked_national`, `source_project_files`; perfil `_quarto-ci.yml`.

## Desenvolvimento inicial

### Adicionado

- Fundação do projeto R, Quarto, targets e Shiny.
- Contratos normalizados, aquisição auditável e validações hierárquicas.
- Indicadores agrupados de desigualdade, concentração e polarização.
- Estrutura dos três produtos de divulgação.
- Manifesto real de 53 fontes oficiais e cache bruto 2017–2024, com SHA-256.

### Corrigido

- Parser do layout monolítico para recuperar os 20 estratos hierárquicos do topo e mapear campos pelo cabeçalho.

### Conhecido

- Divergências monetárias internas nos detalhamentos RTB subnacionais de 2017–2021 são preservadas e exportadas como avisos; as contagens reconciliam.

### Segurança

- Dados brutos, credenciais, bibliotecas e artefatos locais excluídos do Git.
- Publicação condicionada a revisão humana.
