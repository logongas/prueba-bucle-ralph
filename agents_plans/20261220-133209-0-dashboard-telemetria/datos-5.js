// datos-5.js — amplía datos.js para el prototipo 5 (ver idea2.md).
// Añade a cada issue la línea de cierre que la fábrica escribiría al cerrar (sesion: "cierre"):
//   tipo     : "feat" | "fix" (del commit del squash)
//   tamano   : líneas del diff del issue, solo servidor/ y cliente/, separadas en código y tests
//   calidad  : foto de la calidad del producto tras el issue (herramientas de Java y TS), con dos histogramas:
//              cobertura_ficheros    = nº de ficheros con cobertura 0–10 %, 10–20 %... 90–100 % (10 tramos)
//              loc_markdown y loc_otros = líneas de Markdown y de XML, HTML, JSON, YAML... (lo que no es código ni tests)
//              funciones_crap = nº de funciones con CRAP > 30 (CRAP = CC² × (1 − cobertura de la función)³ + CC)
//              crap_funciones = nº de funciones con CRAP ≤ 5, 5–10, 10–20, 20–30, 30–50, 50–100, > 100 (7 tramos)
//              tamano_funciones = nº de funciones con ≤ 5, 6–10, 11–20, 21–30, 31–50, 51–100, > 100 líneas (7 tramos), y tamano_funcion_media
//              tamano_ficheros  = nº de ficheros con ≤ 50, 51–100, 101–200, 201–300, 301–500, 501–1.000, > 1.000 líneas (7 tramos), y tamano_fichero_media
//              complejidad_funciones = nº de funciones con complejidad ciclomática 1, 2... 10, 11–15, 16–20, > 20 (13 tramos)
//   preguntas: cuántas preguntas hizo la fábrica a una persona en el issue (las del fichero de dudas), 0 si no preguntó
// Los datos reales todavía no traen esta línea: entonces los campos salen a null y las gráficas lo dicen.
(function () {
  "use strict";
  const T = window.TL;

  function mulberry32(a) { return function () { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  const rnd = mulberry32(2026);
  const normal = () => { let u = 0, v = 0; while (!u) u = rnd(); while (!v) v = rnd(); return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v); };
  const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
  // Generador aparte para las preguntas, para no cambiar el resto de los datos inventados
  const rndP = mulberry32(77);
  const poissonP = (l) => { let k = 0, p = 1; const L = Math.exp(-l); do { k++; p *= rndP(); } while (p > L); return k - 1; };
  // Generador aparte para los histogramas de calidad (complejidad de cada función, cobertura de cada fichero)
  const rndH = mulberry32(99);
  const normalH = () => { let u = 0, v = 0; while (!u) u = rndH(); while (!v) v = rndH(); return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v); };
  const gammaH = (a) => { if (a < 1) return gammaH(a + 1) * rndH() ** (1 / a); const d = a - 1 / 3, c = 1 / Math.sqrt(9 * d); for (;;) { let x, v; do { x = normalH(); v = 1 + c * x; } while (v <= 0); v = v * v * v; const u = rndH(); if (Math.log(u) < 0.5 * x * x + d - d * v + d * Math.log(v)) return d * v; } };
  const betaH = (m, k) => { const a = gammaH(m * k), b = gammaH((1 - m) * k); return a / (a + b); };
  // Tramos del histograma de CRAP: hasta 5, hasta 10, 20, 30 (el límite), 50, 100 y más de 100
  const TRAMOS_CRAP = [5, 10, 20, 30, 50, 100];
  const tramoCrap = (v) => { const k = TRAMOS_CRAP.findIndex((t) => v <= t); return k < 0 ? TRAMOS_CRAP.length : k; };
  // Tramos de los histogramas de tamaño: líneas por función y por fichero (el último tramo es «más de»)
  const TRAMOS_FUNCION = [5, 10, 20, 30, 50, 100], TRAMOS_FICHERO = [50, 100, 200, 300, 500, 1000];
  const tramo = (v, T) => { const k = T.findIndex((t) => v <= t); return k < 0 ? T.length : k; };
  // Tamaño de cada fichero: lognormal con la media que lleva el producto (muchos pequeños y unos pocos enormes)
  function ficherosTam(n, media) {
    const hist = Array(TRAMOS_FICHERO.length + 1).fill(0); let suma = 0;
    for (let k = 0; k < n; k++) { const v = Math.max(1, Math.round(media * Math.exp(0.8 * normalH() - 0.32))); suma += v; hist[tramo(v, TRAMOS_FICHERO)]++; }
    return { media: suma / n, hist };
  }
  // Tramos del histograma de complejidad: 1, 2... 10, 11–15, 16–20, más de 20
  const tramoCC = (c) => (c <= 10 ? c - 1 : c <= 15 ? 10 : c <= 20 ? 11 : 12);
  // Complejidad de cada función: geométrica (muchas de 1 o 2, unas pocas muy complejas) con la media que lleva el producto
  // También su tamaño (líneas), que crece con su complejidad, y
  // el CRAP de cada función: CC² × (1 − cobertura)³ + CC, con la cobertura de la función (casi todas o del todo probadas o nada)
  function funcionesCC(n, media, cobMedia, lineasMedia) {
    const p = 1 / media, hist = Array(13).fill(0), histCrap = Array(TRAMOS_CRAP.length + 1).fill(0), histTam = Array(TRAMOS_FUNCION.length + 1).fill(0);
    let suma = 0, crap = 0, sumaTam = 0;
    for (let k = 0; k < n; k++) {
      const c = 1 + Math.floor(Math.log(1 - rndH()) / Math.log(1 - p)); suma += c; hist[tramoCC(c)]++;
      const cob = betaH(cobMedia / 100, 1.2);
      const v = c * c * (1 - cob) ** 3 + c;
      if (v > 30) crap++;
      histCrap[tramoCrap(v)]++;
      const tam = Math.max(1, Math.round(c * (lineasMedia / media) * Math.exp(0.5 * normalH() - 0.125)));
      sumaTam += tam; histTam[tramo(tam, TRAMOS_FUNCION)]++;
    }
    return { media: suma / n, hist, crap, histCrap, tamMedia: sumaTam / n, histTam };
  }
  // Cobertura de cada fichero: beta con la media del lenguaje (hay ficheros sin probar y ficheros al 100 %)
  function ficherosCob(n, media, hist) {
    let suma = 0;
    for (let k = 0; k < n; k++) { const c = 100 * betaH(media / 100, 2.5); suma += c; hist[Math.min(9, Math.floor(c / 10))]++; }
    return suma / n;
  }

  // Añade la línea "cierre" a los datos inventados
  function generar5() {
    const D = T.generar();
    const q = { loc: 2400, locTests: 900, locMd: 1500, locOtros: 1800, tamFuncion: 12, tamFichero: 140, cobJava: 64, cobTs: 48, ccn: 2.4, dup: 2.2, avisos: 8, vuln: 0 };
    for (const i of D.issues) {
      const fix = /Deshacer|Validación|Límite|Mensaje|Accesibilidad|Cabeceras/.test(i.titulo) || rnd() < 0.15;
      const refactor = /Refactor|código muerto|Actualizar|Dependabot|Tests e2e|ArchUnit/.test(i.titulo);
      // el tamaño sale de la misma complejidad latente que el coste (así coste y tamaño están relacionados)
      const total = Math.round(Math.exp(Math.log(fix ? 70 : 260) + 0.85 * i.complejidad + 0.35 * normal()));
      const fTests = clamp(0.3 + 0.1 * normal(), 0.05, 0.6);
      const parte = (n) => { const mod = Math.round(n * clamp(0.18 + 0.08 * normal(), 0.02, 0.5)), del = Math.round(n * clamp(0.08 + 0.05 * normal(), 0, 0.4)); return { anadidas: Math.max(0, n - mod - del), modificadas: mod, eliminadas: del }; };
      const tamCodigo = parte(Math.round(total * (1 - fTests))), tamTests = parte(Math.round(total * fTests));
      const ficheros = Math.max(1, Math.round(Math.sqrt(total) * 0.6 + rnd() * 3));
      // la calidad va a la deriva: crece el código, la cobertura sube si el issue trae tests, los refactors limpian
      const antes = { ...q };
      q.loc += tamCodigo.anadidas - tamCodigo.eliminadas;
      q.locTests += tamTests.anadidas - tamTests.eliminadas;
      // la documentación (Markdown) y los ficheros de configuración y marcado (XML, HTML, JSON, YAML...) crecen con el código
      q.locMd += Math.max(0, Math.round(total * clamp(0.12 + 0.06 * normalH(), 0, 0.4)));
      q.locOtros += Math.round(total * clamp(0.08 + 0.05 * normalH(), -0.05, 0.3));
      const empuje = (fTests - 0.31) * 6 + (refactor ? 1.5 : 0);
      q.cobJava = clamp(q.cobJava + empuje * 0.6 + 0.8 * normal(), 30, 95);
      q.cobTs = clamp(q.cobTs + empuje * 0.7 + 0.9 * normal(), 20, 95);
      q.ccn = clamp(q.ccn + (refactor ? -0.12 : total > 300 ? 0.06 : 0.015) + 0.02 * normal(), 1.5, 9);
      q.tamFuncion = clamp(q.tamFuncion + (refactor ? -0.25 : total > 300 ? 0.12 : 0.02) + 0.05 * normalH(), 4, 60);
      q.tamFichero = clamp(q.tamFichero + (refactor ? -8 : total > 300 ? 3 : 0.5) + 2 * normalH(), 40, 1500);
      q.dup = clamp(q.dup + (refactor ? -0.25 : 0.05 * Math.log(total + 1) - 0.23) + 0.12 * normal(), 0.5, 15);
      q.avisos = Math.max(0, Math.round(q.avisos + (refactor ? -3 : total / 200) + 1.5 * normal()));
      q.vuln = Math.max(0, q.vuln + (/Actualizar|Dependabot/.test(i.titulo) ? -q.vuln : rnd() < 0.07 ? 1 + (rnd() < 0.3) : 0));
      const ultimo = D.lineas.filter((l) => l.issue === i.issue).at(-1);
      const locJava = Math.round(q.loc * 0.55), locTs = Math.round(q.loc * 0.45), nFunciones = Math.round(0.75 * q.loc / q.tamFuncion);
      const nFicheros = Math.max(2, Math.round(q.loc / q.tamFichero)), nJava = Math.max(1, Math.round(nFicheros * 0.55));
      const histCob = Array(10).fill(0);
      const cobJava = ficherosCob(nJava, q.cobJava, histCob), cobTs = ficherosCob(nFicheros - nJava, q.cobTs, histCob);
      const cc = funcionesCC(nFunciones, q.ccn, (cobJava * locJava + cobTs * locTs) / (locJava + locTs), q.tamFuncion);
      const tf = ficherosTam(nFicheros, q.tamFichero);
      D.lineas.push({
        fecha: ultimo.fecha, inicio_ms: i.cerrado, issue: i.issue, sesion: "cierre", tipo: fix ? "fix" : "feat",
        // si preguntó (hay sesión «Humano»), de 1 en adelante: los issues más complejos dejan más dudas
        preguntas: D.lineas.some((l) => l.issue === i.issue && l.fase === "Humano") ? 1 + poissonP(1 + 0.8 * Math.max(0, i.complejidad)) : 0,
        tamano: { ficheros, codigo: tamCodigo, tests: tamTests },
        calidad: {
          loc: { java: locJava, ts: locTs }, loc_tests: Math.round(q.locTests), loc_markdown: q.locMd, loc_otros: q.locOtros, tests: Math.round(q.locTests / 14),
          cobertura: { java: +cobJava.toFixed(1), ts: +cobTs.toFixed(1) },
          cobertura_ficheros: histCob,
          funciones: nFunciones, complejidad_media: +cc.media.toFixed(2),
          complejidad_funciones: cc.hist,
          ficheros: nFicheros, tamano_fichero_media: +tf.media.toFixed(1), tamano_ficheros: tf.hist,
          tamano_funcion_media: +cc.tamMedia.toFixed(1), tamano_funciones: cc.histTam, funciones_crap: cc.crap, crap_funciones: cc.histCrap,
          duplicacion_pct: +q.dup.toFixed(2), avisos: q.avisos,
          vulnerabilidades: { critica: q.vuln > 3 ? 1 : 0, alta: Math.min(q.vuln, 2), media: Math.max(0, q.vuln - 2) },
        },
      });
      i.tipoGen = fix ? "fix" : "feat"; void antes;
    }
    return D;
  }

  async function cargar5() {
    const q = new URLSearchParams(location.search);
    if (q.get("datos") === "reales") {
      try { return await T.cargarGithub({ repo: q.get("repo") || undefined, rama: q.get("rama") || undefined }); }
      catch (e) { console.warn(e); alert("No se han podido leer los datos reales de GitHub; uso los inventados."); }
    }
    return generar5();
  }

  // Indicadores de calidad de una foto (la calidad de la línea de cierre); null si no hay foto
  const div = (a, b) => (b ? a / b : null);
  function calDe(q) {
    if (!q) return null;
    const loc = q.loc.java + q.loc.ts;
    return {
      cobertura: div(q.cobertura.java * q.loc.java + q.cobertura.ts * q.loc.ts, loc),
      complejidad: q.complejidad_media,
      crap: q.funciones_crap != null ? div(100 * q.funciones_crap, q.funciones) : null,
      histCobertura: q.cobertura_ficheros ?? null, histComplejidad: q.complejidad_funciones ?? null, histCrap: q.crap_funciones ?? null,
      tamFuncion: q.tamano_funcion_media ?? null, histTamFuncion: q.tamano_funciones ?? null,
      tamFichero: q.tamano_fichero_media ?? null, histTamFichero: q.tamano_ficheros ?? null,
      duplicacion: q.duplicacion_pct,
      avisos: div(1000 * q.avisos, loc),
      vulnerabilidades: q.vulnerabilidades.critica + q.vulnerabilidades.alta,
      loc, locTests: q.loc_tests, locMd: q.loc_markdown ?? null, locOtros: q.loc_otros ?? null, tests: q.tests,
    };
  }
  // a − b campo a campo (los histogramas, tramo a tramo); null donde falta alguno de los dos
  function restar(a, b) {
    if (Array.isArray(a)) return Array.isArray(b) ? a.map((v, k) => restar(v, b[k] ?? 0)) : null;
    if (a && typeof a === "object") { const r = {}; for (const k in a) r[k] = restar(a[k], b?.[k]); return r; }
    return typeof a === "number" && typeof b === "number" && isFinite(a) && isFinite(b) ? a - b : null;
  }

  // Separa las líneas "cierre" de las sesiones y deja en cada issue sus campos derivados
  function preparar5(D) {
    const cierres = new Map();
    const lineas = D.lineas.filter((l) => { if (l.sesion === "cierre") { cierres.set(l.issue, l); return false; } return true; });
    const P = T.preparar({ ...D, lineas });
    let previa = null;
    const I = [...P.issues].sort((a, b) => a.cerrado - b.cerrado);
    for (const i of I) {
      const c = cierres.get(i.issue);
      i.tipo = c?.tipo ?? null;
      i.preguntas = c?.preguntas ?? null;
      const tc = c?.tamano;
      i.lineas = tc ? ["codigo", "tests"].reduce((s, k) => s + tc[k].anadidas + tc[k].modificadas + tc[k].eliminadas, 0) : null;
      i.lineasCodigo = tc ? tc.codigo.anadidas + tc.codigo.modificadas + tc.codigo.eliminadas : null;
      i.tam = tc;
      i.talla = i.lineas == null ? null : TALLAS.find((t) => i.lineas < t.hasta).n;
      // minutos que el issue estuvo esperando al humano: del fin de la sesión «Humano» al inicio de la siguiente
      let espera = 0; const ss = i.sesiones;
      for (let k = 0; k < ss.length - 1; k++) if (ss[k].fase === "Humano") espera += Math.max(0, ss[k + 1].inicio_ms - (ss[k].inicio_ms + ss[k].duracion_ms)) / 60000;
      i.esperaMin = espera;
      i.plazoMin = i.leadH * 60;
      // La foto del producto al cerrar (cal) y su cambio respecto al commit anterior (calCambio, positivo o negativo):
      // cada issue se valora por calCambio. Si la línea de cierre trae calidad_cambio (metricas/calidad_cambio.py),
      // la foto anterior es calidad − calidad_cambio (null: no se sabe cómo era); si no, la del issue anterior.
      const q = c?.calidad ?? null;
      i.cal = calDe(q);
      const antes = c && "calidad_cambio" in c ? (c.calidad_cambio == null ? undefined : calDe(restar(q, c.calidad_cambio))) : previa;
      i.calCambio = i.cal && antes ? restar(i.cal, antes) : null;
      // ¿el issue dejó la calidad peor que la encontró? (alguno de los indicadores empeora más que un umbral)
      const d = i.calCambio;
      i.empeora = d ? (d.cobertura < -0.5 || d.complejidad > 0.03 || d.crap > 0.3 || d.tamFuncion > 0.2 || d.tamFichero > 5 || d.duplicacion > 0.2 || d.vulnerabilidades > 0) : null;
      if (i.cal) previa = i.cal;
    }
    return P;
  }

  // Tallas de camiseta por líneas cambiadas (código + tests)
  const TALLAS = [{ n: "XS", hasta: 50 }, { n: "S", hasta: 200 }, { n: "M", hasta: 500 }, { n: "L", hasta: 1500 }, { n: "XL", hasta: Infinity }];

  Object.assign(T, { generar5, cargar5, preparar5, TALLAS, restar });
})();
