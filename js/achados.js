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
