// datos.js — lo comparten los 4 prototipos.
//  1. Genera telemetría INVENTADA con el formato exacto de telemetria.jsonl (factory/formatos.md, «Telemetría»).
//  2. Sabe cargar la telemetría REAL del repositorio de GitHub (agents_plans/*/telemetria.jsonl).
//  3. Trae las cuentas estadísticas que usan las gráficas (media, cuantiles, histogramas, KDE, EWMA...).
// Todo cuelga de window.TL.
(function () {
  "use strict";

  // ---------- Aleatorio con semilla (para que los datos inventados sean siempre los mismos) ----------
  function mulberry32(a) {
    return function () {
      a |= 0; a = (a + 0x6d2b79f5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  let rnd = mulberry32(42);
  const normal = () => { let u = 0, v = 0; while (!u) u = rnd(); while (!v) v = rnd(); return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v); };
  const lognormal = (mu, sigma) => Math.exp(mu + sigma * normal());
  const poisson = (l) => { let L = Math.exp(-l), k = 0, p = 1; do { k++; p *= rnd(); } while (p > L); return k - 1; };
  const pick = (arr, w) => { const s = w.reduce((a, b) => a + b, 0); let r = rnd() * s; for (let i = 0; i < arr.length; i++) { r -= w[i]; if (r <= 0) return arr[i]; } return arr[arr.length - 1]; };

  // ---------- Precios de lista inventados ($ por millón de tokens) ----------
  const PRECIOS = {
    "claude-opus-5-5": [5, 25, 0.5, 6.25], "claude-sonnet-5-5": [3, 15, 0.3, 3.75],
    "claude-fable-5-1": [10, 50, 1, 12.5], "claude-haiku-4-5-20251001": [1, 5, 0.1, 1.25],
    "claude-opus-4-8[1m]": [5, 25, 0.5, 6.25], "claude-sonnet-4-6": [3, 15, 0.3, 3.75],
  };

  const TITULOS = ["Esqueleto de la aplicación", "Añadir tarea", "Listar tareas", "Completar tarea", "Borrar tarea",
    "Texto del botón de añadir", "Tamaño de tarea", "Contador de tareas pendientes", "Botón para borrar las completadas",
    "Título de la página", "Placeholder en el campo de tarea nueva", "Añadir ArchUnit", "Filtrar por estado", "Editar tarea en línea",
    "Ordenar por fecha", "Fecha límite de la tarea", "Prioridad de la tarea", "Etiquetas de colores", "Búsqueda de tareas",
    "Paginación del listado", "Modo oscuro", "Exportar a CSV", "Importar desde CSV", "Deshacer el borrado", "Arrastrar para ordenar",
    "Subtareas", "Notas en la tarea", "Login con usuario", "Tareas por usuario", "Compartir lista", "Notificaciones",
    "Tareas recurrentes", "Estadísticas de tareas", "API de salud con versión", "Migrar a PostgreSQL", "Validación del título",
    "Límite de 200 caracteres", "Mensaje de lista vacía", "Atajos de teclado", "Traducción al inglés", "Accesibilidad del formulario",
    "Tests e2e del listado", "Cabeceras de seguridad", "Caché del listado", "Contador en la pestaña", "Archivar tareas",
    "Papelera", "Vista calendario", "Vista kanban", "Colores por prioridad", "Tareas favoritas", "Duplicar tarea", "Mover entre listas",
    "Varias listas", "Renombrar lista", "Borrar lista", "Iconos en los botones", "Animación al completar", "Responsive en móvil",
    "PWA instalable", "Sincronizar sin conexión", "Logs estructurados", "Métricas Prometheus", "Docker compose", "Dependabot",
    "Actualizar Angular", "Actualizar Spring Boot", "Quitar código muerto", "Refactor del servicio", "Documentar la API"];

  const slug = (s) => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/[^a-z0-9]+/g, "-").replace(/(^-|-$)/g, "");

  // ---------- Generador de datos inventados ----------
  function generar(opts = {}) {
    rnd = mulberry32(opts.semilla ?? 42);
    const nIssues = opts.issues ?? 70;
    const t0 = Date.parse("2026-08-03T09:00:00+02:00"), t1 = Date.parse("2026-12-19T20:00:00+01:00");
    const issues = [], lineas = [];
    for (let i = 0; i < nIssues; i++) {
      const n = i + 1, titulo = TITULOS[i % TITULOS.length];
      const prog = i / (nIssues - 1);                     // 0 al principio, 1 al final: la fábrica «aprende»
      const z = normal();                                  // complejidad latente del issue
      const comp = Math.exp(0.55 * z - 0.35 * prog);       // multiplicador de tamaño (baja con el tiempo)
      let t = t0 + (t1 - t0) * (i + rnd() * 0.6) / nIssues;
      // horario humano: de 8 a 23, y menos el fin de semana
      const d = new Date(t); if (d.getHours() < 8) d.setHours(8 + Math.floor(rnd() * 4)); if ((d.getDay() === 0 || d.getDay() === 6) && rnd() < 0.6) d.setDate(d.getDate() + (d.getDay() === 6 ? 2 : 1)); t = d.getTime();
      // los modelos cambian con el tiempo (cambio de régimen)
      const era = prog < 0.3 ? 0 : prog < 0.65 ? 1 : 2;
      const modeloFase = () => era === 0 ? pick(["claude-opus-4-8[1m]", "claude-sonnet-4-6"], [3, 2]) : era === 1 ? pick(["claude-opus-5-5", "claude-sonnet-5-5"], [3, 2]) : pick(["claude-fable-5-1", "claude-opus-5-5", "claude-sonnet-5-5"], [3, 2, 1]);
      const modeloSiguiente = era === 0 ? "claude-sonnet-4-6" : "claude-sonnet-5-5";
      let vuelta = 0;
      const sesion = (fase, nombre, donde, modelo, escala, extra = {}) => {
        const turnos = Math.max(3, Math.round(lognormal(Math.log(8 * escala), 0.45)));
        const salida = Math.round(turnos * lognormal(Math.log(260), 0.35));
        const cacheLeida = Math.round(turnos * lognormal(Math.log(22000), 0.3));
        const cacheEscrita = Math.round(cacheLeida * lognormal(Math.log(0.12), 0.5));
        const entrada = Math.round(turnos * lognormal(Math.log(1.2), 0.6)) + 6;
        const razon = Math.round(salida * lognormal(Math.log(0.15), 0.7));
        const subs = rnd() < 0.18 * Math.min(escala, 3) ? 1 + poisson(0.8) : 0;
        const tokens = { entrada, salida, cache_leida: cacheLeida, cache_escrita: cacheEscrita, razonamiento: razon };
        const p = PRECIOS[modelo];
        let coste = (entrada * p[0] + salida * p[1] + cacheLeida * p[2] + cacheEscrita * p[3]) / 1e6;
        const modelos = { [modelo]: { coste_usd: coste, entrada, salida, cache_leida: cacheLeida, cache_escrita: cacheEscrita } };
        if (subs) { // los subagentes van con haiku o sonnet
          const sm = era === 0 ? "claude-haiku-4-5-20251001" : pick(["claude-haiku-4-5-20251001", "claude-sonnet-5-5"], [1, 1]);
          const q = PRECIOS[sm], s2 = { entrada: subs * 20, salida: subs * 1800, cache_leida: subs * 90000, cache_escrita: subs * 15000 };
          const c2 = (s2.entrada * q[0] + s2.salida * q[1] + s2.cache_leida * q[2] + s2.cache_escrita * q[3]) / 1e6;
          modelos[sm] = { coste_usd: c2, ...s2 }; coste += c2;
        }
        const durApi = Math.round(turnos * lognormal(Math.log(3600), 0.4) + salida * 9);
        const durClaude = Math.round(durApi * (1.1 + rnd() * 0.6));
        const dur = Math.round(durClaude + (donde === "sandbox" ? lognormal(Math.log(9000), 0.3) : 400));
        const l = {
          fecha: iso(t), inicio_ms: Math.round(t), issue: n, vuelta, fase, sesion: nombre, donde, session_id: uuid(),
          rc: 0, resultado: "success", error: false, duracion_ms: dur, duracion_claude_ms: durClaude, duracion_api_ms: durApi,
          turnos, tokens, modelos, coste_usd: coste, subagentes: subs, permisos_denegados: rnd() < 0.06 ? 1 + poisson(0.5) : 0, ...extra,
        };
        if (extra.resultado === "timeout") Object.assign(l, { rc: 124, error: true, duracion_ms: 7200000, duracion_claude_ms: null, duracion_api_ms: null, turnos: null, tokens: null, modelos: null, coste_usd: null, subagentes: null, permisos_denegados: null });
        lineas.push(l); t += l.duracion_ms + lognormal(Math.log(20000), 0.8);
        return l;
      };
      const red = (fase, dentro) => {
        const ok = rnd() > 0.08;
        const l = { fecha: iso(t), inicio_ms: Math.round(t), issue: n, vuelta, fase, sesion: "red de seguridad", donde: "verificar", session_id: null, rc: ok ? 0 : 1,
          resultado: ok ? "bien" : "mal", error: !ok, dentro_de_sesion: dentro, duracion_ms: Math.round(lognormal(Math.log(70000), 0.25)),
          duracion_claude_ms: null, duracion_api_ms: null, turnos: null, tokens: null, modelos: null, coste_usd: null, subagentes: null, permisos_denegados: null };
        lineas.push(l); t += l.duracion_ms + 5000; return ok;
      };
      // Preguntas al humano al principio (a veces)
      if (rnd() < 0.25 + 0.2 * Math.max(0, z)) {
        vuelta++; sesion("Humano", "siguiente-fase", "host", modeloSiguiente, 1.2);
        t += lognormal(Math.log(3 * 3600e3), 1.0); // el humano tarda en contestar
        vuelta++; sesion("Respondido", "dudas-respuestas", "host", era === 0 ? "claude-opus-4-8[1m]" : "claude-opus-5-5", 1.3);
      }
      const FASES = ["Planeando", "Implementando", "Creando tests", "Depurando"];
      const ESC = { Planeando: 2.2, Implementando: 3.5, "Creando tests": 2.6, Depurando: 2.8 };
      for (const f of FASES) {
        const reps = 1 + poisson(0.25 * comp + (f === "Depurando" ? 0.4 * comp : 0));
        for (let r = 0; r < reps; r++) {
          vuelta++;
          sesion(f, "siguiente-fase", "host", modeloSiguiente, 1.0);
          const timeout = rnd() < 0.015 * comp;
          sesion(f, "do-factory-fase-" + slug(f), "sandbox", modeloFase(), ESC[f] * comp, timeout ? { resultado: "timeout" } : {});
        }
      }
      vuelta++; sesion("Terminado", "siguiente-fase", "host", modeloSiguiente, 1.0);
      let ok = red("Terminado", false);
      if (!ok) { vuelta++; sesion("Depurando", "do-factory-fase-depurando", "sandbox", modeloFase(), 2 * comp); red("Terminado", false); }
      vuelta++; sesion("Respondido", "cerrar-respuestas", "host", era === 0 ? "claude-opus-4-8[1m]" : "claude-opus-5-5", 1.1);
      const ultimo = lineas[lineas.length - 1];
      issues.push({ issue: n, titulo, carpeta: `agents_plans/${n}-${slug(titulo)}`, cerrado: ultimo.inicio_ms + ultimo.duracion_ms, complejidad: z });
    }
    return { origen: "inventados", issues, lineas };
  }

  function iso(ms) { // con la zona horaria, como la fábrica
    const d = new Date(ms), off = -d.getTimezoneOffset(), s = off >= 0 ? "+" : "-", p = (x) => String(Math.floor(Math.abs(x))).padStart(2, "0");
    return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())}${s}${p(off / 60)}:${p(off % 60)}`;
  }
  function uuid() { return "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx".replace(/[xy]/g, (c) => { const r = (rnd() * 16) | 0; return (c === "x" ? r : (r & 3) | 8).toString(16); }); }

  // ---------- Carga de los datos reales desde GitHub ----------
  // Una llamada a la API (el árbol de la rama) y un fetch a raw.githubusercontent.com por issue.
  async function cargarGithub({ repo = "logongas/prueba-bucle-ralph", rama = "developer", carpeta = "agents_plans" } = {}) {
    const arbol = await (await fetch(`https://api.github.com/repos/${repo}/git/trees/${rama}?recursive=1`)).json();
    if (!arbol.tree) throw new Error(arbol.message || "sin árbol");
    const rutas = arbol.tree.map((x) => x.path).filter((p) => p.startsWith(carpeta + "/") && p.endsWith("/telemetria.jsonl"));
    const issues = [], lineas = [];
    await Promise.all(rutas.map(async (ruta) => {
      const txt = await (await fetch(`https://raw.githubusercontent.com/${repo}/${rama}/${ruta}`)).text();
      const ls = txt.split("\n").map((s) => { try { return JSON.parse(s); } catch { return null; } }).filter((x) => x && typeof x === "object" && x.sesion !== "vuelta");
      if (!ls.length) return;
      const dir = ruta.split("/").slice(-2)[0], m = dir.match(/^(\d+)-(.*)$/);
      const titulo = m ? m[2].replace(/-/g, " ").replace(/^./, (c) => c.toUpperCase()) : dir;
      ls.forEach((l) => lineas.push(l));
      const ultimo = ls.reduce((a, b) => (a.inicio_ms > b.inicio_ms ? a : b));
      issues.push({ issue: ls[0].issue, titulo, carpeta: ruta.replace(/\/telemetria\.jsonl$/, ""), cerrado: ultimo.inicio_ms + (ultimo.duracion_ms || 0) });
    }));
    issues.sort((a, b) => a.cerrado - b.cerrado);
    lineas.sort((a, b) => a.inicio_ms - b.inicio_ms);
    return { origen: `${repo}@${rama}`, issues, lineas };
  }

  // ?datos=reales en la URL -> intenta GitHub; si falla, inventados.
  async function cargar() {
    const q = new URLSearchParams(location.search);
    if (q.get("datos") === "reales") {
      try { return await cargarGithub({ repo: q.get("repo") || undefined, rama: q.get("rama") || undefined }); }
      catch (e) { console.warn("No se han podido leer los datos reales:", e); alert("No se han podido leer los datos reales de GitHub; uso los inventados."); }
    }
    return generar();
  }

  // ---------- Derivados: una fila por sesión y una por issue ----------
  const modeloPrincipal = (l) => { if (!l.modelos) return null; let best = null, c = -1; for (const [m, v] of Object.entries(l.modelos)) if ((v.coste_usd ?? 0) > c) { c = v.coste_usd ?? 0; best = m; } return best; };
  const corto = (m) => (m ? m.replace(/^claude-/, "").replace(/-\d{8}$/, "") : "sin modelo");

  function preparar(D) {
    const sesiones = D.lineas.map((l) => ({
      ...l, t: new Date(l.inicio_ms), min: l.duracion_ms / 60000, coste: l.coste_usd ?? 0,
      modelo: corto(modeloPrincipal(l)), tipo: l.sesion === "red de seguridad" ? "red" : l.sesion === "siguiente-fase" ? "router" : l.sesion.startsWith("do-factory-fase") ? "fase" : "respuestas",
      fallo: l.error === true || (l.rc ?? 0) !== 0,
      tk: l.tokens ? l.tokens.entrada + l.tokens.salida + l.tokens.cache_leida + l.tokens.cache_escrita : 0,
      hitRatio: l.tokens ? l.tokens.cache_leida / (l.tokens.cache_leida + l.tokens.cache_escrita + l.tokens.entrada) : null,
      apiRatio: l.duracion_api_ms && l.duracion_ms ? l.duracion_api_ms / l.duracion_ms : null,
    }));
    const porIssue = new Map();
    for (const s of sesiones) { if (!porIssue.has(s.issue)) porIssue.set(s.issue, []); porIssue.get(s.issue).push(s); }
    const issues = D.issues.map((i) => {
      const ss = porIssue.get(i.issue) || [];
      const ini = Math.min(...ss.map((s) => s.inicio_ms));
      const vueltas = Math.max(...ss.map((s) => s.vuelta));
      const porFase = {}; for (const s of ss) porFase[s.fase] = (porFase[s.fase] || 0) + s.coste;
      return {
        ...i, sesiones: ss, n: ss.length, vueltas, coste: sum(ss.map((s) => s.coste)),
        minAgente: sum(ss.filter((s) => !s.dentro_de_sesion).map((s) => s.min)),
        leadH: (i.cerrado - ini) / 3600e3, t: new Date(i.cerrado), inicio: new Date(ini),
        turnos: sum(ss.map((s) => s.turnos ?? 0)), salida: sum(ss.map((s) => s.tokens?.salida ?? 0)), tk: sum(ss.map((s) => s.tk)),
        fallos: ss.filter((s) => s.fallo).length, humano: ss.some((s) => s.fase === "Humano"),
        redesMal: ss.filter((s) => s.resultado === "mal").length, porFase,
        depuraciones: new Set(ss.filter((s) => s.fase === "Depurando").map((s) => s.vuelta)).size,
      };
    });
    return { ...D, sesiones, issues };
  }

  // ---------- Estadística ----------
  const sum = (a) => a.reduce((x, y) => x + y, 0);
  const mean = (a) => (a.length ? sum(a) / a.length : NaN);
  const variance = (a) => { const m = mean(a); return sum(a.map((x) => (x - m) ** 2)) / (a.length - 1); };
  const sd = (a) => Math.sqrt(variance(a));
  const sorted = (a) => [...a].sort((x, y) => x - y);
  const quantile = (a, q) => { const s = sorted(a), p = (s.length - 1) * q, b = Math.floor(p); return s[b + 1] !== undefined ? s[b] + (p - b) * (s[b + 1] - s[b]) : s[b]; };
  const median = (a) => quantile(a, 0.5);
  const geomean = (a) => Math.exp(mean(a.filter((x) => x > 0).map(Math.log)));
  const skew = (a) => { const m = mean(a), s = sd(a), n = a.length; return (n / ((n - 1) * (n - 2))) * sum(a.map((x) => ((x - m) / s) ** 3)); };
  const kurt = (a) => { const m = mean(a), s = sd(a); return mean(a.map((x) => ((x - m) / s) ** 4)) - 3; };
  const fdBins = (a) => { const iqr = quantile(a, 0.75) - quantile(a, 0.25); const h = 2 * iqr * Math.pow(a.length, -1 / 3); return h > 0 ? Math.max(5, Math.min(60, Math.ceil((Math.max(...a) - Math.min(...a)) / h))) : 10; };
  function kde(a, xs, bw) { const n = a.length; bw = bw || 1.06 * sd(a) * Math.pow(n, -0.2); const k = 1 / (Math.sqrt(2 * Math.PI) * bw * n); return xs.map((x) => k * sum(a.map((v) => Math.exp(-0.5 * ((x - v) / bw) ** 2)))); }
  const linspace = (a, b, n) => Array.from({ length: n }, (_, i) => a + ((b - a) * i) / (n - 1));
  const ewma = (a, alpha) => { const out = []; let m = a[0]; for (const x of a) { m = alpha * x + (1 - alpha) * m; out.push(m); } return out; };
  const rolling = (a, w, f = mean) => a.map((_, i) => f(a.slice(Math.max(0, i - w + 1), i + 1)));
  function linreg(x, y) { const mx = mean(x), my = mean(y); let sxy = 0, sxx = 0, syy = 0; for (let i = 0; i < x.length; i++) { sxy += (x[i] - mx) * (y[i] - my); sxx += (x[i] - mx) ** 2; syy += (y[i] - my) ** 2; } const b = sxy / sxx; return { a: my - b * mx, b, r: sxy / Math.sqrt(sxx * syy), r2: (sxy * sxy) / (sxx * syy) }; }
  function pearson(x, y) { return linreg(x, y).r; }
  function bootstrapCI(a, f = mean, B = 2000, alpha = 0.05) { const r = mulberry32(7), n = a.length, st = []; for (let b = 0; b < B; b++) { const s = []; for (let i = 0; i < n; i++) s.push(a[(r() * n) | 0]); st.push(f(s)); } return [quantile(st, alpha / 2), quantile(st, 1 - alpha / 2)]; }
  const ecdf = (a) => { const s = sorted(a); return { x: s, y: s.map((_, i) => (i + 1) / s.length) }; };
  // inversa de la normal (Acklam), para los QQ-plots
  function qnorm(p) { const a = [-39.69683028665376, 220.9460984245205, -275.9285104469687, 138.357751867269, -30.66479806614716, 2.506628277459239], b = [-54.47609879822406, 161.5858368580409, -155.6989798598866, 66.80131188771972, -13.28068155288572], c = [-0.007784894002430293, -0.3223964580411365, -2.400758277161838, -2.549732539343734, 4.374664141464968, 2.938163982698783], d = [0.007784695709041462, 0.3224671290700398, 2.445134137142996, 3.754408661907416]; const pl = 0.02425; let q, r; if (p < pl) { q = Math.sqrt(-2 * Math.log(p)); return (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1); } if (p <= 1 - pl) { q = p - 0.5; r = q * q; return ((((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q) / (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1); } q = Math.sqrt(-2 * Math.log(1 - p)); return -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1); }
  // PCA 2D por iteración de potencias sobre la matriz de covarianzas de datos estandarizados
  function pca2(rows) { const n = rows.length, p = rows[0].length; const mu = Array.from({ length: p }, (_, j) => mean(rows.map((r) => r[j]))); const sg = Array.from({ length: p }, (_, j) => sd(rows.map((r) => r[j])) || 1); const Z = rows.map((r) => r.map((v, j) => (v - mu[j]) / sg[j])); const C = Array.from({ length: p }, (_, i) => Array.from({ length: p }, (_, j) => sum(Z.map((z) => z[i] * z[j])) / (n - 1))); const comps = [], vals = []; let M = C.map((r) => [...r]); for (let k = 0; k < 2; k++) { let v = Array(p).fill(1 / Math.sqrt(p)); for (let it = 0; it < 200; it++) { const w = M.map((r) => sum(r.map((x, j) => x * v[j]))); const nn = Math.sqrt(sum(w.map((x) => x * x))); v = w.map((x) => x / nn); } const lam = sum(M.map((r, i) => v[i] * sum(r.map((x, j) => x * v[j])))); comps.push(v); vals.push(lam); M = M.map((r, i) => r.map((x, j) => x - lam * v[i] * v[j])); } const tr = sum(C.map((r, i) => r[i])); return { scores: Z.map((z) => comps.map((c) => sum(z.map((x, j) => x * c[j])))), comps, explained: vals.map((l) => l / tr) }; }
  const semana = (d) => { const x = new Date(d); x.setHours(0, 0, 0, 0); x.setDate(x.getDate() - ((x.getDay() + 6) % 7)); return x; };

  // ---------- Formato ----------
  const fmt = {
    usd: (x) => (x == null || isNaN(x) ? "—" : x.toLocaleString("es-ES", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + " $"),
    n: (x, d = 0) => (x == null || isNaN(x) ? "—" : x.toLocaleString("es-ES", { maximumFractionDigits: d, minimumFractionDigits: d })),
    min: (m) => (m == null || isNaN(m) ? "—" : m < 60 ? `${m.toFixed(1)} min` : `${Math.floor(m / 60)} h ${String(Math.round(m % 60)).padStart(2, "0")} min`),
    pct: (x) => (x == null || isNaN(x) ? "—" : (100 * x).toLocaleString("es-ES", { maximumFractionDigits: 1 }) + " %"),
    tk: (x) => (x >= 1e6 ? (x / 1e6).toLocaleString("es-ES", { maximumFractionDigits: 1 }) + " M" : x >= 1e3 ? (x / 1e3).toLocaleString("es-ES", { maximumFractionDigits: 0 }) + " k" : String(x)),
  };

  // Paleta (la de referencia validada: 8 ranuras en orden fijo)
  const PALETA = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647"];
  const FASES = ["Humano", "Respondido", "Planeando", "Implementando", "Creando tests", "Depurando", "Terminado", "Error"];
  const colorFase = Object.fromEntries(FASES.map((f, i) => [f, PALETA[i]]));
  const MODELOS = ["opus-4-8[1m]", "sonnet-4-6", "haiku-4-5", "opus-5-5", "sonnet-5-5", "fable-5-1", "sin modelo"];
  const colorModelo = Object.fromEntries(MODELOS.map((m, i) => [m, PALETA[i]]));

  window.TL = { generar, cargarGithub, cargar, preparar, fmt, PALETA, FASES, MODELOS, colorFase, colorModelo, semana, corto,
    st: { sum, mean, variance, sd, sorted, quantile, median, geomean, skew, kurt, fdBins, kde, linspace, ewma, rolling, linreg, pearson, bootstrapCI, ecdf, qnorm, pca2 } };
})();
