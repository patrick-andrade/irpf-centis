// Testes de fumaça das páginas Explorar num navegador de verdade (Chrome ou
// Edge headless via puppeteer-core), sobre o site renderizado em output/site e
// servido sob o mesmo subcaminho do GitHub Pages. Pegam o que os testes de
// unidade não veem: erro em tempo de execução, arquivo que não foi copiado,
// layout que esconde o gráfico, regressão de acessibilidade.
//
// Pré-requisito: `quarto render` (ou o site já renderizado em output/site).
// Uso: npm run smoke   (NAVEGADOR=<executável> para escolher o navegador)
import { test, before, after } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { createRequire } from "node:module";
import puppeteer from "puppeteer-core";
import { servir } from "../../scripts/servir.mjs";
import { caminhoNavegador } from "../../scripts/navegador.mjs";

const require = createRequire(import.meta.url);
const axeFonte = fs.readFileSync(require.resolve("axe-core/axe.min.js"), "utf8");
const pasta = process.env.SITE ?? "output/site";
const LIMITE_MS = Number(process.env.LIMITE_PRIMEIRO_GRAFICO_MS ?? 3000);

let servidor;
let navegador;
let base;

before(async () => {
  assert.ok(fs.existsSync(path.join(pasta, "explorar", "evolucao.html")), `site não renderizado em ${pasta}`);
  servidor = await servir({ raiz: pasta, prefixo: "/irpf-centis" });
  base = `http://127.0.0.1:${servidor.address().port}/irpf-centis`;
  navegador = await puppeteer.launch({
    executablePath: caminhoNavegador(), headless: true,
    args: ["--no-first-run", "--no-default-browser-check", "--no-sandbox"]
  });
});

after(async () => {
  await navegador?.close();
  servidor?.close();
});

// Abre a página e registra erros de console, exceções e respostas 4xx/5xx da
// própria origem. Pedidos ao CDN do runtime OJS do Quarto (marked, highlight)
// não contam: a página não depende deles.
async function abrir(caminho, { bloquearCdn = false, largura = 1280 } = {}) {
  const pagina = await navegador.newPage();
  await pagina.setViewport({ width: largura, height: 900 });
  const problemas = [];
  pagina.on("pageerror", (e) => problemas.push(`exceção: ${e.message}`));
  pagina.on("console", (m) => {
    if (m.type() === "error" && !/Failed to load resource/.test(m.text())) problemas.push(`console: ${m.text()}`);
  });
  pagina.on("response", (r) => {
    const url = r.url();
    if (url.startsWith(base) && r.status() >= 400 && !url.endsWith("favicon.ico")) problemas.push(`${r.status()} ${url}`);
  });
  if (bloquearCdn) {
    await pagina.setRequestInterception(true);
    pagina.on("request", (r) => (r.url().includes("cdn.jsdelivr.net") ? r.abort() : r.continue()));
  }
  const inicio = Date.now();
  await pagina.goto(`${base}/${caminho}`, { waitUntil: "domcontentloaded" });
  return { pagina, problemas, inicio };
}

async function esperarGrafico(pagina, seletor = "svg[class^=plot]") {
  await pagina.waitForSelector(seletor, { timeout: 15000 });
}

// Erros de OJS aparecem na página, não no console. Conta só os visíveis: com o
// CDN bloqueado, o runtime do Quarto falha ao buscar o `marked` numa célula
// oculta, sem efeito sobre a página.
async function errosOjs(pagina) {
  return pagina.$$eval(".observablehq--error", (els) => els
    .filter((e) => e.getBoundingClientRect().height > 0)
    .map((e) => e.textContent.slice(0, 200)));
}

async function escolher(pagina, rotulo, valor) {
  await pagina.evaluate((rotulo, valor) => {
    const label = [...document.querySelectorAll("label")].find((l) => l.textContent.trim() === rotulo);
    const select = document.getElementById(label.getAttribute("for"));
    select.value = String(valor);
    select.dispatchEvent(new Event("change", { bubbles: true }));
  }, rotulo, valor);
}

async function axe(pagina) {
  await pagina.evaluate(axeFonte);
  const resultado = await pagina.evaluate(async () => {
    // A barra de navegação e o rodapé são do tema do Quarto; o alvo aqui é o conteúdo.
    const r = await window.axe.run(document.querySelector("main") ?? document, {
      runOnly: { type: "tag", values: ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa"] }
    });
    return r.violations.filter((v) => ["serious", "critical"].includes(v.impact))
      .map((v) => `${v.id}: ${v.nodes.slice(0, 3).map((n) => n.target.join(" ")).join(" | ")}`);
  });
  return resultado;
}

async function leitura(pagina) {
  return pagina.$eval(".leitura-ponto", (e) => e.textContent.trim());
}

test("Evolução: abre, desenha rápido e sem erros", async () => {
  const { pagina, problemas, inicio } = await abrir("explorar/evolucao.html?geo=BR&comparar=SP,PE&sem_topo=1");
  await esperarGrafico(pagina);
  const ms = Date.now() - inicio;
  assert.ok(ms < LIMITE_MS, `primeiro gráfico em ${ms} ms (limite ${LIMITE_MS})`);
  assert.deepEqual(await errosOjs(pagina), []);
  const titulo = await pagina.$eval("#titulo-evolucao", (e) => e.textContent);
  assert.match(titulo, /Brasil, São Paulo e Pernambuco/);
  // Série sem o top 0,01%: legenda de linhas aparece.
  assert.ok(await pagina.$(".legenda-linhas"));
  assert.deepEqual(problemas, []);
  await pagina.close();
});

test("Evolução: filtro muda a URL; leitura por ponteiro e por teclado", async () => {
  const { pagina } = await abrir("explorar/evolucao.html");
  await esperarGrafico(pagina);
  await escolher(pagina, "Geografia", "SP");
  await escolher(pagina, "Indicador", "top_1_share");
  await pagina.waitForFunction(() => location.search.includes("geo=SP") && location.search.includes("ind=top_1_share"));
  assert.match(await pagina.$eval("#titulo-evolucao", (e) => e.textContent), /Participação do top 1% — São Paulo/);

  await escolher(pagina, "Ler os valores do ano", 2018);
  await pagina.waitForFunction(() => document.querySelector(".leitura-ponto").textContent.includes("2018"));
  assert.match(await leitura(pagina), /^2018 · São Paulo: \d+,\d% · 2018 não é comparável$/);
  await escolher(pagina, "Ler os valores do ano", "");

  // O ponteiro do Plot só pega pontos a até 40 px: passa sobre um ponto da série.
  // hover() rola até o ponto antes de mover o mouse.
  await (await pagina.$("svg[class^=plot] circle")).hover();
  await pagina.waitForFunction(() => /^\d{4} · /.test(document.querySelector(".leitura-ponto").textContent.trim()));
  await pagina.close();
});

test("Evolução: link da visão é lido na abertura", async () => {
  const { pagina } = await abrir("explorar/evolucao.html?geo=PE&ind=palma&conceito=RTB");
  await esperarGrafico(pagina);
  const titulo = await pagina.$eval("#titulo-evolucao", (e) => e.textContent);
  assert.match(titulo, /Palma .* — Pernambuco/);
  await pagina.close();
});

test("Evolução: tabela e CSV em pt-BR", async () => {
  const { pagina } = await abrir("explorar/evolucao.html?geo=BR");
  await esperarGrafico(pagina);
  const aba = await pagina.$$eval("a.nav-link", (as) => as.findIndex((a) => a.textContent.trim() === "Tabela"));
  await (await pagina.$$("a.nav-link"))[aba].click();
  await pagina.waitForSelector(".tabela-explorar caption", { visible: true });
  // Captura o arquivo gerado em vez de baixá-lo.
  await pagina.evaluate(() => {
    window.__blobs = [];
    const original = URL.createObjectURL;
    URL.createObjectURL = (blob) => { window.__blobs.push(blob); return original(blob); };
  });
  await pagina.evaluate(() => [...document.querySelectorAll("button")].find((b) => b.textContent.includes("CSV")).click());
  const texto = await pagina.evaluate(async () => {
    const bytes = new Uint8Array(await window.__blobs[0].arrayBuffer());
    return { bom: bytes[0] === 0xef && bytes[1] === 0xbb && bytes[2] === 0xbf, texto: new TextDecoder().decode(bytes) };
  });
  assert.ok(texto.bom, "CSV sem BOM");
  // O TextDecoder descarta o BOM, já conferido acima nos bytes.
  assert.match(texto.texto, /^"Ano";"Geografia";"Serie";"Conceito";"Indicador";"Valor"\r\n2017;"Brasil";"Todos os grupos";/);
  assert.match(texto.texto, /;0,\d+\r\n/);
  await pagina.close();
});

test("Evolução: funciona sem o CDN", async () => {
  const { pagina } = await abrir("explorar/evolucao.html", { bloquearCdn: true });
  await esperarGrafico(pagina);
  assert.deepEqual(await errosOjs(pagina), []);
  await pagina.close();
});

test("Evolução: sem violações graves de acessibilidade (axe)", async () => {
  const { pagina } = await abrir("explorar/evolucao.html?geo=BR&comparar=SP");
  await esperarGrafico(pagina);
  assert.deepEqual(await axe(pagina), []);
  await pagina.close();
});

test("Relatórios: figuras SVG do módulo JS carregam, com texto alternativo", async () => {
  for (const [caminho, minimo] of [["reports/report.html", 9], ["reports/executive-summary.html", 3]]) {
    const { pagina, problemas } = await abrir(caminho);
    await pagina.waitForSelector("img[src*='figuras/']");
    const imagens = await pagina.$$eval("img[src*='figuras/']", (imgs) => Promise.all(imgs.map(async (img) => {
      if (!img.complete) await new Promise((r) => { img.onload = r; img.onerror = r; });
      return { src: img.getAttribute("src"), alt: img.getAttribute("alt") ?? "", largura: img.naturalWidth };
    })));
    assert.ok(imagens.length >= minimo, `${caminho}: ${imagens.length} figuras`);
    for (const img of imagens) {
      assert.ok(img.largura > 0, `${img.src} não carregou`);
      assert.ok(img.alt.length > 40, `${img.src} sem texto alternativo`);
    }
    assert.deepEqual(problemas, []);
    await pagina.close();
  }
});

// Em 375 px a página não rola na horizontal: a tabela larga rola dentro da
// região criada por filters/tabela-rolavel.lua, que precisa ser focável e ter
// nome para quem rola pelo teclado.
test("Páginas de texto: sem rolagem horizontal em 375 px; tabelas rolam na própria região", async () => {
  const caminhos = [
    "reports/report.html", "reports/executive-summary.html", "reports/technical-appendix.html",
    "docs/methodology.html", "docs/limitations.html", "docs/data-dictionary.html", "fontes/index.html"
  ];
  for (const caminho of caminhos) {
    const { pagina } = await abrir(caminho, { largura: 375 });
    await pagina.waitForNetworkIdle({ idleTime: 300 }).catch(() => {});
    const r = await pagina.evaluate(() => ({
      largura: document.documentElement.scrollWidth,
      janela: window.innerWidth,
      tabelas: [...document.querySelectorAll("main table")].map((t) => {
        const regiao = t.closest(".tabela-rolavel");
        const rotulo = regiao?.getAttribute("aria-labelledby");
        return {
          regiao: regiao?.getAttribute("role") === "region" && regiao.getAttribute("tabindex") === "0",
          nome: Boolean(regiao?.getAttribute("aria-label") || (rotulo && document.getElementById(rotulo)?.textContent.trim()))
        };
      })
    }));
    assert.ok(r.largura <= r.janela, `${caminho}: página com ${r.largura} px numa janela de ${r.janela} px`);
    for (const t of r.tabelas) assert.deepEqual(t, { regiao: true, nome: true }, caminho);
    await pagina.close();
  }
});

// Checagens comuns a cada página Explorar: abre com o estado do link, desenha
// dentro do limite, sem erro nem 404, e sem violação grave de acessibilidade.
const paginas = [
  { caminho: "explorar/topos.html?geo=SP&ano=2023", titulo: "#titulo-topos", espera: /São Paulo/ },
  { caminho: "explorar/estados.html?ano=2018&ind=top_1_share", titulo: "#titulo-estados", espera: /Participação do top 1%, 2018/ },
  { caminho: "explorar/rendimentos.html?geo=SP&ano=2023&grupo=exempt", titulo: "#titulo-rendimentos", espera: /Alíquota efetiva média/ },
  { caminho: "explorar/simples.html?geo=SC&ano=2024", titulo: "#titulo-simples-centis", espera: /Santa Catarina, 2024/ },
  { caminho: "explorar/bens.html?geo=BR&ano=2024", titulo: "#titulo-bens", espera: /Patrimônio médio/ },
  { caminho: "explorar/dividas.html?geo=AC&ano=2022", titulo: "#titulo-dividas", espera: /Dívida média/ }
];

for (const p of paginas) {
  test(`${p.caminho.split("?")[0]}: abre com o estado do link, rápido, sem erros e acessível`, async () => {
    const { pagina, problemas, inicio } = await abrir(p.caminho);
    await esperarGrafico(pagina);
    const ms = Date.now() - inicio;
    assert.ok(ms < LIMITE_MS, `primeiro gráfico em ${ms} ms`);
    assert.deepEqual(await errosOjs(pagina), []);
    assert.match(await pagina.$eval(p.titulo, (e) => e.textContent), p.espera);
    assert.deepEqual(await axe(pagina), []);
    assert.deepEqual(problemas, []);
    await pagina.close();
  });
}

test("Topos: caixas com variação e frases de contagem", async () => {
  const { pagina } = await abrir("explorar/topos.html?geo=BR&ano=2019");
  await esperarGrafico(pagina);
  const variacoes = await pagina.$$eval(".caixa-valor-variacao", (es) => es.map((e) => e.textContent));
  assert.equal(variacoes.length, 4);
  assert.ok(variacoes.every((v) => v.endsWith("ante 2018 (2018 não comparável)")), variacoes.join(" | "));
  const rodape = await pagina.$eval(".bloco-rodape", (e) => e.textContent);
  assert.match(rodape, /Brasil, 2019: o top 0,01% reúne [\d.]+ declarações/);
  await pagina.close();
});

test("Topos: a comparação de 2024 com 2023 leva a ressalva de 2023", async () => {
  const { pagina } = await abrir("explorar/topos.html?geo=BR&ano=2024");
  await esperarGrafico(pagina);
  const variacoes = await pagina.$$eval(".caixa-valor-variacao", (es) => es.map((e) => e.textContent));
  assert.ok(variacoes.length > 0 && variacoes.every((v) => v.endsWith("ante 2023 (2023 atípico)")), variacoes.join(" | "));
  const textos = await pagina.$$eval("svg[class^=plot] text", (ts) => ts.map((t) => t.textContent));
  assert.ok(textos.includes("atípico"), "faixa de 2023 sem rótulo");
  await pagina.close();
});

test("Estados: mapa com 27 UFs e ordem por nome na URL e na tabela", async () => {
  const { pagina } = await abrir("explorar/estados.html");
  await esperarGrafico(pagina);
  await escolher(pagina, "Ordenar UFs por", "nome");
  await pagina.waitForFunction(() => location.search.includes("ordem=nome"));
  const primeira = await pagina.$eval(".tabela-explorar tbody tr th", (e) => e.textContent);
  assert.equal(primeira, "Acre");
  const ufs = await pagina.$$eval("svg[class^=plot] text", (ts) => ts.map((t) => t.textContent).filter((t) => /^[A-Z]{2}$/.test(t)));
  assert.equal(new Set(ufs).size, 27);
  await pagina.close();
});

test("Rendimentos: trocar a geografia baixa o arquivo dela e redesenha", async () => {
  const { pagina, problemas } = await abrir("explorar/rendimentos.html?geo=BR");
  await esperarGrafico(pagina);
  await escolher(pagina, "Geografia", "RJ");
  await pagina.waitForFunction(() => location.search.includes("geo=RJ"));
  await pagina.waitForFunction(() => document.querySelectorAll("svg[class^=plot]").length >= 3);
  assert.deepEqual(await errosOjs(pagina), []);
  assert.deepEqual(problemas, []);
  await pagina.close();
});

test("Ajuda: o \"?\" abre a definição pelo teclado", async () => {
  const { pagina } = await abrir("explorar/topos.html");
  await esperarGrafico(pagina);
  const botao = await pagina.$("button.icone-ajuda");
  await botao.focus();
  await pagina.keyboard.press("Enter");
  const aberto = await pagina.$eval("button.icone-ajuda", (b) => ({
    expandido: b.getAttribute("aria-expanded"),
    visivel: !document.getElementById(b.getAttribute("aria-controls")).hidden
  }));
  assert.deepEqual(aberto, { expandido: "true", visivel: true });
  await pagina.keyboard.press("Escape");
  assert.equal(await pagina.$eval("button.icone-ajuda", (b) => b.getAttribute("aria-expanded")), "false");
  await pagina.close();
});

test("Visão geral: caixas, cartões de pergunta e links para as páginas", async () => {
  const { pagina, problemas } = await abrir("explorar/index.html");
  await pagina.waitForSelector(".caixa-valor-numero");
  assert.equal((await pagina.$$(".caixa-valor")).length, 4);
  const links = await pagina.$$eval(".cartao-pergunta a", (as) => as.map((a) => a.getAttribute("href")));
  assert.equal(links.length, 6);
  assert.ok(links.every((h) => /^(topos|evolucao|rendimentos|simples|estados|bens)\.html/.test(h)), links.join(" "));
  assert.deepEqual(await axe(pagina), []);
  assert.deepEqual(problemas, []);
  await pagina.close();
});

test("Dados: os cinco CSV completos existem e têm cabeçalho", async () => {
  const { pagina } = await abrir("explorar/dados.html");
  await pagina.waitForSelector("a[href$='.csv']");
  const resultados = await pagina.$$eval("a[href$='.csv']", (as) => Promise.all(as.map(async (a) => {
    const r = await fetch(a.href);
    const texto = await r.text();
    return { href: a.getAttribute("href"), status: r.status, primeira: texto.split("\n")[0] };
  })));
  assert.equal(resultados.length, 5);
  for (const r of resultados) {
    assert.equal(r.status, 200, r.href);
    assert.match(r.primeira, /^"?[a-z_]+"?,/, r.href);
  }
  await pagina.close();
});

// Página inicial: os seis achados desenham, cada um com o número de impacto,
// um gráfico com nome acessível e o link para a página Explorar; em 375 px a
// página não rola na horizontal.
test("Início: seis achados com número, gráfico e link, nas duas larguras", async () => {
  for (const largura of [1280, 375]) {
    const { pagina, problemas } = await abrir("index.html", { largura });
    await pagina.waitForFunction(() => document.querySelectorAll(".achado .achado-grafico svg[role=img]").length === 6, { timeout: 15000 });
    const r = await pagina.evaluate(() => ({
      achados: [...document.querySelectorAll(".achado")].map((a) => ({
        id: a.id,
        numero: a.querySelector(".achado-numero")?.textContent.trim(),
        rotulo: a.querySelector(".achado-grafico svg")?.getAttribute("aria-label") ?? "",
        link: a.querySelector(".achado-explorar a")?.getAttribute("href")
      })),
      largura: document.documentElement.scrollWidth,
      janela: window.innerWidth
    }));
    assert.deepEqual(r.achados.map((a) => a.id),
      ["achado-concentracao", "achado-aliquota", "achado-isencao", "achado-tempo", "achado-simples", "achado-patrimonio"]);
    for (const a of r.achados) {
      assert.match(a.numero ?? "", /^\d+(,\d)?%$/, `${a.id}: número "${a.numero}"`);
      assert.ok(a.rotulo.length > 40 && !a.rotulo.includes("NaN"), `${a.id}: ${a.rotulo}`);
      assert.match(a.link ?? "", /\/explorar\/[a-z]+\.html$/, a.id);
    }
    assert.ok(r.largura <= r.janela, `${largura}: página com ${r.largura} px`);
    assert.deepEqual(await errosOjs(pagina), []);
    if (largura === 1280) assert.deepEqual(await axe(pagina), []);
    assert.deepEqual(problemas, []);
    await pagina.close();
  }
});

// Página de fontes: tabelas do confronto com a coluna do nosso valor, uma
// ficha por fonte citada, sem violação grave de acessibilidade.
test("Fontes: confronto com a literatura, fichas e acessibilidade", async () => {
  const { pagina, problemas } = await abrir("fontes/index.html");
  await pagina.waitForNetworkIdle({ idleTime: 300 }).catch(() => {});
  const r = await pagina.evaluate(() => ({
    cabecalhos: [...document.querySelectorAll("main table thead")].map((t) => t.textContent),
    fichas: [...document.querySelectorAll("#confronto ol a[href]")].map((a) => a.href)
  }));
  assert.ok(r.cabecalhos.length >= 2, "esperava ao menos duas tabelas de confronto");
  assert.ok(r.cabecalhos.every((c) => c.includes("Nosso valor")), r.cabecalhos.join(" | "));
  // Cada linha do confronto aponta, na lista abaixo da tabela, para a ficha da
  // fonte, dentro de fontes/.
  const fora = r.fichas.filter((h) => !/\/fontes\/[a-z0-9_]+\.html$/.test(h));
  assert.ok(r.fichas.length > 0 && fora.length === 0, fora.join(" "));
  assert.deepEqual(await axe(pagina), []);
  assert.deepEqual(problemas, []);
  await pagina.close();
});

// Todos os links internos das páginas do site resolvem, e as âncoras do
// glossário para onde apontam os "?" existem.
test("Links internos resolvem, inclusive as âncoras do glossário", async () => {
  const origens = [
    "index.html", "glossario.html", "explorar/index.html", "explorar/evolucao.html", "explorar/topos.html",
    "explorar/rendimentos.html", "explorar/simples.html", "explorar/bens.html", "explorar/dividas.html", "explorar/estados.html",
    "explorar/dados.html", "fontes/index.html"
  ];
  const vistos = new Map();
  for (const origem of origens) {
    const { pagina } = await abrir(origem);
    await pagina.waitForNetworkIdle({ idleTime: 300 }).catch(() => {});
    const hrefs = await pagina.$$eval("a[href]", (as) => as.map((a) => a.href));
    for (const href of hrefs) {
      if (!href.startsWith(base) || vistos.has(href.split("#")[0] + "#" + (href.split("#")[1] ?? ""))) continue;
      const [endereco, ancora] = href.split("#");
      const r = await pagina.evaluate(async (u) => (await fetch(u, { method: "GET" })).status, endereco);
      vistos.set(`${endereco}#${ancora ?? ""}`, true);
      assert.equal(r, 200, `${origem} → ${href}`);
      if (ancora && endereco.endsWith("glossario.html")) {
        const html = await pagina.evaluate(async (u) => (await fetch(u)).text(), endereco);
        assert.ok(html.includes(`id="${ancora}"`), `âncora #${ancora} ausente no glossário (${origem})`);
      }
    }
    await pagina.close();
  }
  assert.ok(vistos.size > 20);
});

test("Links antigos do painel (app/?aba=…) levam à página Explorar com o mesmo estado", async () => {
  // A página de destino pode reescrever a URL (acrescenta padrões, muda a
  // ordem): o teste confere o caminho e os parâmetros, não a string.
  const casos = [
    ["app/?aba=evolucao&geo=SP&comparar=RJ&ind=top_1_share", "explorar/evolucao.html", { geo: "SP", comparar: "RJ", ind: "top_1_share" }],
    ["app/?aba=topos&ano=2023&geo=PE", "explorar/topos.html", { ano: "2023", geo: "PE" }],
    ["app/?aba=metodologia", "glossario.html", {}],
    ["app/", "explorar/index.html", {}]
  ];
  for (const [origem, caminho, parametros] of casos) {
    const { pagina } = await abrir(origem);
    await pagina.waitForFunction((c) => location.pathname.endsWith(c), { timeout: 10000 }, caminho);
    await pagina.waitForNetworkIdle({ idleTime: 300 }).catch(() => {});
    const busca = await pagina.evaluate(() => Object.fromEntries(new URLSearchParams(location.search)));
    for (const [k, v] of Object.entries(parametros)) assert.equal(busca[k], v, `${origem}: ${k}`);
    await pagina.close();
  }
});

test("Evolução: ano sem valor na fonte aparece como lacuna, não some", async () => {
  // SP na RB9 não tem 2023 na fonte.
  const { pagina } = await abrir("explorar/evolucao.html?geo=SP&conceito=RB9");
  await esperarGrafico(pagina);
  const ticks = await pagina.$$eval("svg[class^=plot] text", (ts) => ts.map((t) => t.textContent));
  assert.ok(ticks.includes("2023"));
  await escolher(pagina, "Ler os valores do ano", 2023);
  await pagina.waitForFunction(() => document.querySelector(".leitura-ponto").textContent.includes("2023"));
  assert.match(await leitura(pagina), /São Paulo: sem valor divulgado/);
  await pagina.close();
});
