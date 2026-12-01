// Achados da página inicial: o eixo com lupa, os números que o texto cita e os
// dois gráficos desenhados no jsdom, com os dados reais de explorar/dados.
import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import { JSDOM } from "jsdom";
import {
  posicaoLupa, X_MAX, fatosAchados, parcelaIsenta, graficoAliquotaAchado, graficoComposicaoAchado,
  fatosFatias, graficoFatias, fatosTempo, graficoTempoAchado, ANO_FORA_DA_SERIE, fatosSimples, graficoSimplesAchado
} from "../../js/achados.js";
import { paraLinhas } from "../../js/dados.js";
import { contrasteComBranco, achados as paleta, cores } from "../../js/tokens.js";

const { document } = new JSDOM("").window;
const ler = (caminho) => JSON.parse(fs.readFileSync(new URL(`../../${caminho}`, import.meta.url), "utf8"));
const br = ler("explorar/dados/rendimentos/BR.json");
const achados = ler("explorar/dados/achados.json");
const aliquota = paraLinhas(br.aliquota);
const composicao = paraLinhas(achados.composicao);
const ano = Math.max(...composicao.map((r) => r.year));
const fatos = fatosAchados({ aliquota, composicao, ano });
const fatias = fatosFatias(paraLinhas(ler("explorar/dados/patrimonio/BR.json").grupos), ano);
const tempo = fatosTempo(aliquota);
const simples = fatosSimples(paraLinhas(ler("explorar/dados/simples-brasil.json").grupos_rb9), ano);
const topos = paraLinhas(ler("explorar/dados/topos.json").metricas);

test("lupa: centis em passo 1, grupos do topo em passo 1,2, sem buracos", () => {
  assert.equal(posicaoLupa(50), 50);
  assert.equal(posicaoLupa(99), 99);
  assert.ok(Math.abs(posicaoLupa(101) - 100.2) < 1e-9);
  assert.ok(Math.abs(posicaoLupa(111) - (99 + 10 * 1.2)) < 1e-9);
  assert.equal(X_MAX, posicaoLupa(120));
  const codigos = [...Array(99).keys()].map((i) => i + 1).concat([101, 102, 103, 104, 105, 106, 107, 108, 109, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120]);
  const posicoes = codigos.map(posicaoLupa);
  for (let i = 1; i < posicoes.length; i++) assert.ok(posicoes[i] > posicoes[i - 1]);
});

test("composição: as quatro parcelas somam 1 em cada grupo", () => {
  for (const r of composicao) {
    const soma = r.tributavel + r.exclusiva + r.outros_isentos + r.dividendos;
    assert.ok(Math.abs(soma - 1) < 1e-4, `${r.year}/${r.bin_code}: ${soma}`);
  }
});

test("fatos: o pico fica antes do topo e o topo tem mais renda isenta que o meio", () => {
  assert.ok(fatos.pico.bin_code < 100, `pico no grupo ${fatos.pico.bin_code}`);
  assert.ok(fatos.topo.effective_rate < fatos.pico.effective_rate);
  assert.ok(parcelaIsenta(fatos.cTopo) > 0.5);
  assert.ok(parcelaIsenta(fatos.cTopo) > parcelaIsenta(fatos.c50));
  assert.ok(fatos.comp.every((r) => r.bin_code >= 10));
});

test("gráficos dos achados: imagem com rótulo, chamadas e as duas larguras", () => {
  for (const largura of [343, 900]) {
    const a = graficoAliquotaAchado(fatos, { largura, document });
    assert.equal(a.getAttribute("role"), "img");
    assert.match(a.getAttribute("aria-label"), /centil/);
    assert.ok([...a.querySelectorAll("tspan, text")].some((t) => /0,01% do topo/.test(t.textContent)));
    const c = graficoComposicaoAchado(fatos, { largura, document });
    assert.equal(c.getAttribute("role"), "img");
    assert.ok([...c.querySelectorAll("tspan, text")].some((t) => /isenta/.test(t.textContent)));
    assert.ok(!c.outerHTML.includes("NaN") && !a.outerHTML.includes("NaN"));
  }
});

test("contraste: texto e destaque a 4,5:1, linha de contexto a 3:1", () => {
  for (const cor of [paleta.tinta, paleta.textoSuave, paleta.destaque, cores.acento]) {
    assert.ok(contrasteComBranco(cor) >= 4.5, `${cor}: ${contrasteComBranco(cor).toFixed(2)}`);
  }
  assert.ok(contrasteComBranco(paleta.contexto) >= 3, `contexto: ${contrasteComBranco(paleta.contexto).toFixed(2)}`);
});

test("fatias: cada medida soma 1 e o 1% do topo confere com a página de topos", () => {
  for (const chave of ["declaracoes", "renda", "bens"]) {
    const soma = fatias.faixas.reduce((acc, f) => acc + f[chave], 0);
    assert.ok(Math.abs(soma - 1) < 1e-9, `${chave}: ${soma}`);
  }
  const br = topos.find((r) => r.geo_code === "BR" && r.year === ano);
  assert.ok(Math.abs(fatias.porId.topo.renda - br.top_1_share) < 1e-4);
  assert.ok(Math.abs(fatias.topo001.renda - br.top_0_01_share) < 1e-4);
  assert.ok(Math.abs(fatias.porId.topo.declaracoes - 0.01) < 1e-4);
});

test("tempo: o ano fora da série vira lacuna e as pontas têm valor", () => {
  assert.ok(tempo.linhas.filter((r) => r.ano === ANO_FORA_DA_SERIE).every((r) => Number.isNaN(r.valor)));
  assert.notEqual(tempo.primeiro, ANO_FORA_DA_SERIE);
  for (const serie of ["pico", "c50", "topo"]) {
    for (const a of [tempo.primeiro, tempo.ultimo]) assert.ok(Number.isFinite(tempo.de(serie, a).valor), `${serie}/${a}`);
  }
  // O último ano bate com a curva do achado da alíquota.
  assert.equal(tempo.de("topo", ano).valor, fatos.topo.effective_rate);
});

test("simples: grupos do topo em ordem, sem o agregado do 1%, e o 0,1% por último", () => {
  assert.ok(simples.grupos.length >= 10);
  assert.ok(!simples.grupos.some((r) => r.bin_code === 100));
  assert.equal(simples.topo.bin_code, 110);
  assert.equal(simples.grupos.at(-1).bin_code, 110);
  assert.ok(simples.topo.aliq_total < simples.topo.aliq_assalariado);
});

test("gráficos novos: imagem com rótulo, chamadas e as duas larguras, sem NaN", () => {
  for (const largura of [343, 900]) {
    const graficos = [
      graficoFatias(fatias, { barras: [{ chave: "declaracoes", rotulo: "declarações" }, { chave: "renda", rotulo: "renda" }], largura, document, ariaLabel: "fatias" }),
      graficoTempoAchado(tempo, { largura, document }),
      graficoSimplesAchado(simples, { largura, document }),
      graficoFatias(fatias, { barras: [{ chave: "renda", rotulo: "renda" }, { chave: "bens", rotulo: "bens e direitos" }], largura, document, ariaLabel: "bens" })
    ];
    for (const g of graficos) {
      assert.equal(g.getAttribute("role"), "img");
      assert.ok(g.getAttribute("aria-label"));
      assert.ok(!g.outerHTML.includes("NaN"), g.getAttribute("aria-label"));
    }
    const textos = (g) => [...g.querySelectorAll("tspan, text")].map((t) => t.textContent);
    assert.ok(textos(graficos[0]).includes("1% do topo"));
    assert.ok(textos(graficos[1]).some((t) => /0,01% do topo/.test(t)));
    assert.ok(textos(graficos[2]).includes("sócio do Simples"));
  }
});
