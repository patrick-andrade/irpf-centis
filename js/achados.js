// Achados da página inicial: um achado por tela, o número de impacto em
// destaque e um gráfico com chamadas grandes. A cor marca só o trecho que é
// notícia; o resto do gráfico fica em cinza-ardósia (tokens `achados`).
import * as Plot from "@observablehq/plot";
import { achados as paleta, fonteSite } from "./tokens.js";
import { percentual } from "./formatos.js";
import { acessivel } from "./graficos.js";

// Eixo com lupa no topo: os centis 1 a 99 ocupam uma unidade cada e os 19
// grupos do 1% do topo (99,1 … 99,9 e 99,91 … 100), 1,2 unidade cada. Em
// escala linear o 1% do topo caberia em 1% da largura, e a queda da alíquota
// dentro dele sumiria. A linha vertical em 99,5 e a nota do gráfico declaram a
// mudança de escala.
export const PASSO_TOPO = 1.2;
export function posicaoLupa(codigo) {
  if (codigo <= 99) return codigo;
  if (codigo <= 109) return 99 + (codigo - 100) * PASSO_TOPO;
  return 99 + 9 * PASSO_TOPO + (codigo - 110) * PASSO_TOPO;
}
export const X_MAX = posicaoLupa(120);
const LIMIAR_LUPA = 99.5;

export const TIPOS_RENDA = ["tributavel", "exclusiva", "outros_isentos", "dividendos"];
export const NOMES_TIPOS = {
  tributavel: "tributável na tabela",
  exclusiva: "tributação exclusiva",
  outros_isentos: "outros isentos",
  dividendos: "lucros e dividendos"
};
export const parcelaIsenta = (r) => r.dividendos + r.outros_isentos;

// Abaixo do centil 10 a renda declarada é tão pequena que a composição oscila
// de um centil para o outro; o gráfico começa ali.
const PRIMEIRO_CENTIL_COMPOSICAO = 10;
const PRIMEIRO_CENTIL_ALIQUOTA = 10;

// Os números que o texto cita, tirados dos mesmos dados dos gráficos.
export function fatosAchados({ aliquota, composicao, ano }) {
  const taxa = aliquota
    // Sem os 10 primeiros centis, como no relatório da SPE de 2025: renda quase
    // nula faz o imposto estimado sobre aplicações dar alíquotas altas e sem sentido.
    .filter((r) => r.year === ano && Number.isFinite(r.effective_rate) && r.bin_code > PRIMEIRO_CENTIL_ALIQUOTA && r.bin_code <= 120)
    .map((r) => ({ ...r, pos: posicaoLupa(r.bin_code) }))
    .sort((a, b) => a.pos - b.pos);
  const comp = composicao
    // Grupo com composição incompleta (parcelas nulas no JSON) não é desenhado.
    .filter((r) => r.year === ano && r.bin_code >= PRIMEIRO_CENTIL_COMPOSICAO && TIPOS_RENDA.every((t) => Number.isFinite(r[t])))
    .map((r) => ({ ...r, pos: posicaoLupa(r.bin_code) }))
    .sort((a, b) => a.pos - b.pos);
  const grupo = (linhas, codigo) => linhas.find((r) => r.bin_code === codigo) ?? null;
  const pico = taxa.reduce((a, b) => (a && a.effective_rate >= b.effective_rate ? a : b), null);
  return {
    ano, taxa, comp, pico,
    topo: grupo(taxa, 120),
    mediana: grupo(taxa, 50),
    c50: grupo(comp, 50),
    cTopo: grupo(comp, 120)
  };
}

function eixoX(compacto) {
  const marcas = compacto
    ? [[1, "1"], [50, "50"], [90, "90"], [99, "99"], [X_MAX, "100"]]
    : [[1, "1"], [25, "25"], [50, "50"], [75, "75"], [90, "90"], [99, "99"], [posicaoLupa(109), "99,9"], [X_MAX, "100"]];
  const mapa = new Map(marcas);
  return {
    domain: [0, X_MAX + 0.6], ticks: marcas.map((m) => m[0]), tickFormat: (v) => mapa.get(v),
    label: compacto ? "centil" : "centil de renda →", labelAnchor: "right", labelArrow: "none", nice: false
  };
}

function base({ largura, marcas, y, ariaLabel, color, document }) {
  const compacto = largura < 560;
  return acessivel(Plot.plot({
    document,
    width: largura, height: compacto ? 320 : 460,
    marginLeft: 8, marginRight: 40, marginTop: 26, marginBottom: 36,
    style: { fontFamily: fonteSite, fontSize: compacto ? "12px" : "13px", color: paleta.textoSuave, background: "transparent", overflow: "visible" },
    x: eixoX(compacto), y, color, marks: marcas, ariaLabel
  }));
}

// Achado 1: a alíquota efetiva sobe até perto do topo e cai dentro dele.
export function graficoAliquotaAchado(fatos, { largura = 640, document } = {}) {
  const { taxa, pico, topo } = fatos;
  const compacto = largura < 560;
  const pct1 = percentual(0.1);
  const grande = compacto ? 17 : 24;
  const marcas = [
    Plot.ruleX([LIMIAR_LUPA], { stroke: paleta.grade }),
    Plot.ruleY([0], { stroke: paleta.referencia, strokeWidth: 0.8 }),
    // A subida em cinza, a queda na cor: a cor marca o trecho que é notícia.
    Plot.line(taxa.filter((r) => r.pos <= pico.pos), {
      x: "pos", y: "effective_rate", stroke: paleta.contexto, strokeWidth: 3, curve: "monotone-x"
    }),
    Plot.line(taxa.filter((r) => r.pos >= pico.pos), {
      x: "pos", y: "effective_rate", stroke: paleta.destaque, strokeWidth: 4, curve: "monotone-x"
    }),
    Plot.dot([pico, topo], {
      x: "pos", y: "effective_rate", r: 6, fill: paleta.destaque, stroke: paleta.fundo, strokeWidth: 2
    }),
    Plot.text([pico], {
      x: "pos", y: "effective_rate", text: () => `${pct1(pico.effective_rate)}\nno centil ${pico.bin_code}`,
      dy: -22, dx: -12, textAnchor: "end", lineAnchor: "bottom", lineHeight: 1.05,
      fontSize: grande, fontWeight: 800, fill: paleta.tinta
    }),
    // Na tela estreita a chamada do topo vai para o vazio acima da subida.
    Plot.arrow([{ x1: compacto ? 30 : 84, y1: compacto ? 0.066 : 0.022, x2: topo.pos - 1, y2: topo.effective_rate + 0.004 }], {
      x1: "x1", y1: "y1", x2: "x2", y2: "y2", bend: -22, stroke: paleta.destaque, strokeWidth: 2, headLength: 10
    }),
    Plot.text([{ x: compacto ? 4 : 83, y: compacto ? 0.07 : 0.022 }], {
      x: "x", y: "y", text: () => `${pct1(topo.effective_rate)}\nno 0,01% do topo`,
      textAnchor: compacto ? "start" : "end", lineAnchor: compacto ? "bottom" : "middle",
      lineHeight: 1.05, dx: compacto ? 0 : -4, fontSize: grande, fontWeight: 800, fill: paleta.destaque
    })
  ];
  // Folga de 2 p.p. acima do pico para caber o rótulo de duas linhas dentro do gráfico.
  const teto = Math.max(0.12, Math.ceil((pico.effective_rate + 0.02) / 0.02) * 0.02);
  return base({
    largura, marcas, document,
    y: { domain: [0, teto], ticks: [0.05, 0.1].filter((t) => t <= teto), tickFormat: percentual(1), axis: "right", tickSize: 0, grid: true, label: null, insetTop: 4 },
    ariaLabel: `Alíquota efetiva por centil de renda, Brasil, ${fatos.ano}. Sobe até ${pct1(pico.effective_rate)} no centil ${pico.bin_code} e cai a ${pct1(topo.effective_rate)} no 0,01% do topo.`
  });
}

function meioDaCamada(r, tipo) {
  let acumulado = 0;
  for (const t of TIPOS_RENDA) {
    if (t === tipo) return acumulado + r[t] / 2;
    acumulado += r[t];
  }
  return null;
}

// Achado 2: no topo, a maior parte da renda é isenta.
export function graficoComposicaoAchado(fatos, { largura = 640, document } = {}) {
  const { comp, cTopo } = fatos;
  const compacto = largura < 560;
  const pct0 = percentual(1);
  const grande = compacto ? 17 : 24;
  const longas = comp.flatMap((r) => TIPOS_RENDA.map((tipo) => ({ pos: r.pos, tipo, v: r[tipo] })));
  const fronteira = comp.map((r) => ({ pos: r.pos, y: 1 - parcelaIsenta(r) }));
  const r115 = comp.find((r) => r.bin_code === 115);
  const marcas = [
    Plot.areaY(longas, { x: "pos", y: "v", fill: "tipo", order: TIPOS_RENDA, curve: "monotone-x" }),
    Plot.ruleX([LIMIAR_LUPA], { stroke: paleta.fundo, strokeWidth: 1.5 }),
    // A fronteira do isento: o achado é a soma das duas camadas de cima.
    Plot.line(fronteira, { x: "pos", y: "y", stroke: paleta.tinta, strokeWidth: 2, curve: "monotone-x" }),
    Plot.text([{ x: 30, y: 0.12 }], {
      x: "x", y: "y", text: () => NOMES_TIPOS.tributavel, fill: paleta.textoSuave, fontSize: compacto ? 12 : 14
    }),
    Plot.text([{ x: compacto ? 72 : 86, y: compacto ? 0.5 : 0.9 }], {
      x: "x", y: "y", text: () => `${pct0(parcelaIsenta(cTopo))} isenta\nno 0,01% do topo`,
      textAnchor: "end", lineAnchor: "middle", lineHeight: 1.05, fontSize: grande, fontWeight: 800, fill: paleta.tinta
    }),
    Plot.arrow([{ x1: compacto ? 74 : 88, y1: compacto ? 0.5 : 0.9, x2: X_MAX - 1.5, y2: 1 - parcelaIsenta(cTopo) + 0.03 }], {
      x1: "x1", y1: "y1", x2: "x2", y2: "y2", bend: 20, stroke: paleta.tinta, strokeWidth: 2, headLength: 10
    })
  ];
  if (r115) {
    marcas.push(Plot.text([{ x: posicaoLupa(113), y: meioDaCamada(r115, "dividendos") }], {
      x: "x", y: "y", text: () => (compacto ? "divi-\ndendos" : "lucros e\ndividendos"),
      fill: paleta.fundo, fontWeight: 700, fontSize: compacto ? 11 : 14, lineHeight: 1.05
    }));
  }
  return base({
    largura, marcas, document,
    y: { domain: [0, 1], ticks: [0.5, 1], tickFormat: pct0, axis: "right", tickSize: 0, label: null },
    color: { domain: TIPOS_RENDA, range: TIPOS_RENDA.map((t) => paleta[t]) },
    ariaLabel: `Composição da renda declarada por centil, Brasil, ${fatos.ano}. A parcela isenta vai de ${pct0(parcelaIsenta(fatos.c50))} no centil 50 a ${pct0(parcelaIsenta(cTopo))} no 0,01% do topo.`
  });
}

// ---------------------------------------------------------------------------
// Achados de concentração e de patrimônio: barras de 100% lado a lado, uma para
// as declarações, outra para a renda (e outra para os bens). As fatias são as
// mesmas nas barras; só a do 1% do topo é colorida, e o número dela fica à
// direita da barra, em verde, porque é o que se compara de uma barra à outra.
export const FAIXAS = [
  { id: "baixo", nome: "metade de baixo", curto: "50% de baixo", de: 0, ate: 0.5 },
  { id: "meio", nome: "do 50 ao 90", curto: "50 a 90", de: 0.5, ate: 0.9 },
  { id: "alto", nome: "do 90 ao 99", curto: "90 a 99", de: 0.9, ate: 0.99 },
  { id: "topo", nome: "1% do topo", curto: "1% do topo", de: 0.99, ate: 1 }
];
const CORES_FAIXAS = { baixo: "#E4E8EA", meio: "#CDD3D7", alto: "#B6BEC4" };
const EPS = 1e-9;

// Grupos folha (1-99, 101-109, 111-120) de patrimonio/<geo>.json: renda RB4,
// bens e declarações somados por faixa, como fração do total do ano.
export function fatosFatias(grupos, ano) {
  const linhas = grupos.filter((r) => r.year === ano);
  const total = (campo) => linhas.reduce((s, r) => s + (r[campo] ?? 0), 0);
  const totais = { contributors: total("contributors"), renda: total("rank_sum_real"), bens: total("assets_sum_real") };
  const somar = (filtro) => {
    const sel = linhas.filter(filtro);
    const s = (campo) => sel.reduce((acc, r) => acc + (r[campo] ?? 0), 0);
    return {
      contributors: s("contributors"), declaracoes: s("contributors") / totais.contributors,
      renda: s("rank_sum_real") / totais.renda, bens: s("assets_sum_real") / totais.bens
    };
  };
  const faixas = FAIXAS.map((f) => ({ ...f, ...somar((r) => r.share_lower >= f.de - EPS && r.share_upper <= f.ate + EPS) }));
  return {
    ano, faixas,
    porId: Object.fromEntries(faixas.map((f) => [f.id, f])),
    topo001: somar((r) => r.share_lower >= 0.9999 - EPS)
  };
}

// barras: [{ chave: "declaracoes" | "renda" | "bens", rotulo, curto? }]; `curto`
// substitui o rótulo na tela estreita.
export function graficoFatias(fatos, { barras, largura = 640, document, ariaLabel } = {}) {
  const compacto = largura < 560;
  const pct0 = percentual(1);
  const margemEsq = compacto ? 82 : 116;
  const margemDir = compacto ? 68 : 84;
  const util = largura - margemEsq - margemDir;
  barras = barras.map((b) => ({ ...b, rotulo: compacto && b.curto ? b.curto : b.rotulo }));
  const linhas = barras.flatMap((b) => {
    let acumulado = 0;
    return fatos.faixas.map((f) => {
      const v = f[b.chave];
      const linha = { barra: b.rotulo, faixa: f.id, nome: f.nome, curto: f.curto, v, x1: acumulado, x2: acumulado + v };
      acumulado += v;
      return linha;
    });
  });
  const cor = (id) => (id === "topo" ? paleta.destaque : CORES_FAIXAS[id]);
  const cabem = linhas.filter((r) => r.faixa !== "topo" && r.v * util > (compacto ? 30 : 38));
  const topos = linhas.filter((r) => r.faixa === "topo");
  const primeira = barras[0].rotulo;
  // Largura aproximada do nome na fonte do gráfico: só entra se couber na fatia.
  const cabeNome = (r) => r.v * util > (compacto ? r.curto.length * 6 : r.nome.length * 7) + 10;
  const nomes = linhas.filter((r) => r.barra === primeira && r.faixa !== "topo" && cabeNome(r));
  const acima = compacto ? -32 : -38;
  return acessivel(Plot.plot({
    document,
    width: largura, height: 46 + barras.length * (compacto ? 62 : 72),
    marginLeft: margemEsq, marginRight: margemDir, marginTop: 34, marginBottom: 6,
    style: { fontFamily: fonteSite, fontSize: compacto ? "12px" : "14px", color: paleta.textoSuave, background: "transparent", overflow: "visible" },
    x: { domain: [0, 1], axis: null },
    y: { domain: barras.map((b) => b.rotulo), label: null, tickSize: 0, padding: 0.28, tickPadding: 10 },
    marks: [
      Plot.barX(linhas, { x1: "x1", x2: "x2", y: "barra", fill: (r) => cor(r.faixa), stroke: paleta.fundo, strokeWidth: 1.5 }),
      Plot.text(cabem, {
        x: (r) => (r.x1 + r.x2) / 2, y: "barra", text: (r) => pct0(r.v), fill: paleta.tinta,
        fontWeight: 600, fontSize: compacto ? 13 : 15
      }),
      // Nomes das faixas acima da primeira barra, onde ela é larga o bastante.
      Plot.text(nomes, {
        x: "x1", y: "barra", text: (r) => (compacto ? r.curto : r.nome), textAnchor: "start", dx: 2,
        dy: acima, fill: paleta.textoSuave, fontSize: compacto ? 11 : 13
      }),
      Plot.text([primeira], {
        x: () => 1, y: (d) => d, text: () => "1% do topo", textAnchor: "start", dx: 8,
        dy: acima, fill: paleta.destaque, fontWeight: 700, fontSize: compacto ? 11 : 13
      }),
      Plot.text(topos, {
        x: () => 1, y: "barra", text: (r) => pct0(r.v), textAnchor: "start", dx: 8,
        fill: paleta.destaque, fontWeight: 800, fontSize: compacto ? 18 : 24
      })
    ],
    ariaLabel
  }));
}

// ---------------------------------------------------------------------------
// Achado da progressividade no tempo: a alíquota do 0,01% do topo, a do centil
// 50 e a do grupo de maior carga, ano a ano. 2018 fica de fora (o grupo do topo
// destoa da série em duas ordens de grandeza; ver a ressalva) e aparece como
// lacuna na linha.
export const ANO_FORA_DA_SERIE = 2018;
const SERIES_TEMPO = ["pico", "c50", "topo"];
const NOMES_SERIES = { pico: "grupo de maior carga", c50: "centil 50", topo: "0,01% do topo" };

export function fatosTempo(aliquota) {
  const anos = [...new Set(aliquota.map((r) => r.year))].sort((a, b) => a - b);
  const linhas = anos.flatMap((ano) => {
    const doAno = aliquota.filter((r) => r.year === ano && Number.isFinite(r.effective_rate) && r.bin_code > PRIMEIRO_CENTIL_ALIQUOTA);
    const fora = ano === ANO_FORA_DA_SERIE;
    const valor = (r) => (fora || !r ? NaN : r.effective_rate);
    const pico = doAno.reduce((a, b) => (a && a.effective_rate >= b.effective_rate ? a : b), null);
    return [
      { ano, serie: "pico", valor: valor(pico), bin_code: pico?.bin_code },
      { ano, serie: "c50", valor: valor(doAno.find((r) => r.bin_code === 50)) },
      { ano, serie: "topo", valor: valor(doAno.find((r) => r.bin_code === 120)) }
    ];
  });
  const de = (serie, ano) => linhas.find((r) => r.serie === serie && r.ano === ano) ?? null;
  const validos = anos.filter((a) => a !== ANO_FORA_DA_SERIE);
  return { linhas, anos, primeiro: validos[0], ultimo: validos[validos.length - 1], de };
}

export function graficoTempoAchado(fatos, { largura = 640, document } = {}) {
  const { linhas, anos, primeiro, ultimo, de } = fatos;
  const compacto = largura < 560;
  const pct1 = percentual(0.1);
  const cor = (s) => (s === "topo" ? paleta.destaque : paleta.contexto);
  const pontas = SERIES_TEMPO.flatMap((s) => [de(s, primeiro), de(s, ultimo)]);
  const maximo = Math.max(...linhas.map((r) => r.valor).filter(Number.isFinite));
  const teto = Math.max(0.14, Math.ceil((maximo + 0.02) / 0.02) * 0.02);
  const meio = anos.find((a) => a > ANO_FORA_DA_SERIE + 2) ?? ultimo;
  return acessivel(Plot.plot({
    document,
    width: largura, height: compacto ? 300 : 400,
    marginLeft: compacto ? 52 : 60, marginRight: compacto ? 52 : 60, marginTop: 16, marginBottom: 30,
    style: { fontFamily: fonteSite, fontSize: compacto ? "12px" : "13px", color: paleta.textoSuave, background: "transparent", overflow: "visible" },
    x: { domain: [anos[0], anos[anos.length - 1]], ticks: compacto ? [primeiro, 2020, 2022, ultimo] : anos, tickFormat: (v) => String(v), label: null, tickSize: 0 },
    // Sem eixo vertical: os valores das pontas estão escritos no gráfico, e o
    // eixo começa no zero.
    y: { domain: [0, teto], axis: null },
    marks: [
      Plot.ruleY([0], { stroke: paleta.referencia, strokeWidth: 0.8 }),
      Plot.text([ANO_FORA_DA_SERIE], {
        x: (d) => d, y: () => teto * 0.45, text: () => `${ANO_FORA_DA_SERIE}\nfora da\nsérie`, fill: paleta.textoSuave,
        fontSize: compacto ? 10 : 12, lineHeight: 1.1
      }),
      ...SERIES_TEMPO.map((s) => Plot.line(linhas.filter((r) => r.serie === s), {
        x: "ano", y: "valor", stroke: cor(s), strokeWidth: s === "topo" ? 4 : 2.5
      })),
      Plot.dot(pontas, { x: "ano", y: "valor", r: 4.5, fill: (r) => cor(r.serie), stroke: paleta.fundo, strokeWidth: 1.5 }),
      // Valores no primeiro e no último ano, o do topo em destaque. No Plot,
      // dx, textAnchor e fontWeight são constantes da marca: uma marca por
      // combinação.
      ...[[primeiro, -8, "end"], [ultimo, 8, "start"]].flatMap(([ano, dx, textAnchor]) => [
        Plot.text(pontas.filter((r) => r.ano === ano && r.serie !== "topo"), {
          x: "ano", y: "valor", text: (r) => pct1(r.valor), dx, textAnchor,
          fill: paleta.tinta, fontWeight: 600, fontSize: compacto ? 12 : 14
        }),
        Plot.text(pontas.filter((r) => r.ano === ano && r.serie === "topo"), {
          x: "ano", y: "valor", text: (r) => pct1(r.valor), dx, textAnchor,
          fill: paleta.destaque, fontWeight: 800, fontSize: compacto ? 15 : 19
        })
      ]),
      // Nome de cada linha logo acima dela, no meio do período.
      Plot.text(SERIES_TEMPO.map((s) => de(s, meio)).filter((r) => r && Number.isFinite(r.valor)), {
        x: "ano", y: "valor", text: (r) => NOMES_SERIES[r.serie], dy: -14, lineAnchor: "bottom",
        fill: (r) => (r.serie === "topo" ? paleta.destaque : paleta.textoSuave), fontSize: compacto ? 12 : 14
      })
    ],
    ariaLabel: `Alíquota efetiva de ${primeiro} a ${ultimo}, Brasil. No 0,01% do topo, vai de ${pct1(de("topo", primeiro).valor)} a ${pct1(de("topo", ultimo).valor)}; no centil 50, de ${pct1(de("c50", primeiro).valor)} a ${pct1(de("c50", ultimo).valor)}; no grupo de maior carga, de ${pct1(de("pico", primeiro).valor)} a ${pct1(de("pico", ultimo).valor)}. ${ANO_FORA_DA_SERIE} fica fora da série.`
  }));
}

// ---------------------------------------------------------------------------
// Achado do Simples: na ordenação da Receita pelo próprio rendimento do Simples
// (RB9), a carga de cada grupo do topo com o IRPJ e a CSLL atribuídos ao lucro,
// ao lado do imposto de um assalariado com a mesma renda.
export function fatosSimples(gruposRb9, ano) {
  const rotulo = (r) => {
    if (r.bin_code <= 99) return `centil ${r.bin_code}`;
    // Décimos do 1% do topo pelo intervalo que cobrem: o grupo 101 vai do
    // centésimo 99,0 ao 99,1.
    if (r.bin_code <= 109) return `99,${r.bin_code - 101}–99,${r.bin_code - 100}`;
    return "0,1% do topo";
  };
  const grupos = gruposRb9
    .filter((r) => r.year === ano && r.bin_code !== 100 && Number.isFinite(r.aliq_total) && Number.isFinite(r.aliq_assalariado))
    .sort((a, b) => a.ordem - b.ordem)
    .map((r) => ({ ...r, rotulo: rotulo(r) }));
  return { ano, grupos, topo: grupos.find((r) => r.bin_code === 110) ?? grupos[grupos.length - 1] };
}

export function graficoSimplesAchado(fatos, { largura = 640, document } = {}) {
  const { grupos, topo } = fatos;
  const compacto = largura < 560;
  const pct1 = percentual(0.1);
  const pct0 = percentual(1);
  const teto = Math.max(0.3, Math.ceil((Math.max(...grupos.map((r) => r.aliq_assalariado)) + 0.02) / 0.05) * 0.05);
  const primeiro = grupos[0];
  const legenda = compacto ? 11 : 13;
  const grande = compacto ? 14 : 17;
  return acessivel(Plot.plot({
    document,
    width: largura, height: 60 + grupos.length * (compacto ? 24 : 28),
    marginLeft: compacto ? 84 : 104, marginRight: compacto ? 48 : 60, marginTop: 34, marginBottom: 26,
    style: { fontFamily: fonteSite, fontSize: compacto ? "12px" : "13px", color: paleta.textoSuave, background: "transparent", overflow: "visible" },
    x: { domain: [0, teto], ticks: [0, 0.1, 0.2, 0.3].filter((t) => t <= teto), tickFormat: pct0, grid: true, label: null, tickSize: 0 },
    y: { domain: grupos.map((r) => r.rotulo), label: null, tickSize: 0, padding: 0.5 },
    marks: [
      Plot.ruleY(grupos, { y: "rotulo", x1: "aliq_total", x2: "aliq_assalariado", stroke: paleta.grade, strokeWidth: 3 }),
      Plot.dot(grupos, { y: "rotulo", x: "aliq_assalariado", r: 5, fill: paleta.contexto }),
      Plot.dot(grupos, { y: "rotulo", x: "aliq_total", r: 6, fill: paleta.destaque }),
      // Legenda no próprio gráfico, sobre a primeira linha.
      // Os dois nomes partem de cada ponto para fora, para não se cruzarem
      // quando os pontos estão perto.
      Plot.text([primeiro], { y: "rotulo", x: "aliq_total", text: () => "sócio do Simples", dy: -16, dx: 6, textAnchor: "end", fill: paleta.destaque, fontWeight: 700, fontSize: legenda }),
      Plot.text([primeiro], { y: "rotulo", x: "aliq_assalariado", text: () => (compacto ? "assalariado" : "assalariado, mesma renda"), dy: -16, dx: -6, textAnchor: "start", fill: paleta.textoSuave, fontSize: legenda }),
      Plot.text([topo], { y: "rotulo", x: "aliq_total", text: (r) => pct1(r.aliq_total), dx: -10, textAnchor: "end", fill: paleta.destaque, fontWeight: 800, fontSize: grande }),
      Plot.text([topo], { y: "rotulo", x: "aliq_assalariado", text: (r) => pct1(r.aliq_assalariado), dx: 10, textAnchor: "start", fill: paleta.tinta, fontWeight: 700, fontSize: grande })
    ],
    ariaLabel: `Carga sobre a renda dos grupos do topo da ordenação pelo rendimento do Simples, Brasil, ${fatos.ano}, com o IRPJ e a CSLL atribuídos ao lucro, comparada ao imposto de um assalariado com a mesma renda. No 0,1% do topo: ${pct1(topo.aliq_total)} contra ${pct1(topo.aliq_assalariado)}.`
  }));
}
