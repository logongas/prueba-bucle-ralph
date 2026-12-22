#!/usr/bin/env python3
"""Inventa los datos que faltan (los de por_inventar) en un JSON de telemetría de telemetria_repo.sh.

Uso:
    python3 -I inventar_datos.py <telemetria-xxx.json> [--semilla N]

Sigue metricas/prompt-inventar-datos.md:
  - Copia el original a <nombre>.reales.json (si no existe) y lee siempre de esa copia.
  - Inventa tipo, preguntas, sesiones (formato de datos.js), ia (calculado de las sesiones)
    y la parte de calidad que no sale de git, con sentido según cada commit.
  - Escribe el resultado en el fichero original con datos_inventados: true.
  - Comprueba que no ha cambiado ningún dato real y que todo cuadra; falla si no.
"""
import argparse
import copy
import datetime as dt
import json
import math
import os
import random
import re
import shutil
import sys

# ---------------------------------------------------------------------------
# Constantes (las de datos.js y dashboard-telemetria.md)
# ---------------------------------------------------------------------------
PRECIOS = {  # $ por millón: entrada, salida, caché leída, caché escrita
    "claude-opus-5-5": [5, 25, 0.5, 6.25], "claude-sonnet-5-5": [3, 15, 0.3, 3.75],
    "claude-fable-5-1": [10, 50, 1, 12.5], "claude-haiku-4-5-20251001": [1, 5, 0.1, 1.25],
    "claude-opus-4-8[1m]": [5, 25, 0.5, 6.25], "claude-sonnet-4-6": [3, 15, 0.3, 3.75],
}
FASES = ["Planeando", "Implementando", "Creando tests", "Depurando"]
ESC = {"Planeando": 2.2, "Implementando": 3.5, "Creando tests": 2.6, "Depurando": 2.8}
ETAPAS = FASES + ["decidir la fase", "leer las respuestas", "leer la revisión final", "fusionar", "verificación"]
TRAMOS_CRAP = [5, 10, 20, 30, 50, 100]
TALLAS = [("XS", 50), ("S", 200), ("M", 500), ("L", 1500), ("XL", math.inf)]
MIN_VENTANA_MS = 20 * 60_000          # un issue dura al menos esto, aunque los commits estén más juntos
PRIMERA_VENTANA_MS = 5 * 86_400_000   # para el primer commit, que no tiene anterior
CAMPOS_INVENTABLES = {"tipo", "preguntas", "ia", "sesiones", "por_inventar", "inventado", "calidad"}


def slug(s):
    import unicodedata
    s = unicodedata.normalize("NFD", s.lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-")


def etapa(sesion):
    if sesion.startswith("do-factory-fase-"):
        return None  # la dice "fase"
    return {"siguiente-fase": "decidir la fase", "dudas-respuestas": "leer las respuestas",
            "cerrar-respuestas": "leer la revisión final", "fusionar": "fusionar",
            "red de seguridad": "verificación"}[sesion]


def etapa_linea(l):
    e = etapa(l["sesion"])
    return l["fase"] if e is None else e


def talla(n):
    return next(t for t, h in TALLAS if n < h)


class Azar(random.Random):
    def lognormal(self, mu, sigma):
        return math.exp(mu + sigma * self.gauss(0, 1))

    def poisson(self, l):
        L, k, p = math.exp(-l), 0, 1.0
        while True:
            k += 1
            p *= self.random()
            if p <= L:
                return k - 1

    def beta_media(self, m, k):
        m = min(0.995, max(0.005, m))
        return self.betavariate(m * k, (1 - m) * k)

    def uuid(self):
        h = "%032x" % self.getrandbits(128)
        return f"{h[:8]}-{h[8:12]}-4{h[13:16]}-{'89ab'[int(h[16], 16) & 3]}{h[17:20]}-{h[20:32]}"


def iso(ms, tz):
    return dt.datetime.fromtimestamp(ms / 1000, tz).isoformat(timespec="seconds")


def lineas_issue(i):
    return sum(i["tamano"][k][c] for k in ("codigo", "tests") for c in ("anadidas", "modificadas", "eliminadas"))


def lineas_tests(i):
    return sum(i["tamano"]["tests"].values())


# ---------------------------------------------------------------------------
# Tipo
# ---------------------------------------------------------------------------
def inventar_tipo(i):
    a = i["asunto"].lower()
    L, Lt = lineas_issue(i), lineas_tests(i)
    # Palabras en español y en inglés (los repositorios de fuera tienen asuntos en inglés).
    if re.search(r"\b(corregir|arreglar|arreglo|bug|error|fallo|falla|fix|solucionar|bien"
                 r"|fixe[sd]|fixing|bugfix|typos?|npe|regression|workaround|correct(ed)?)\b", a):
        return "fix"
    if re.search(r"refactor|renombrar|mover|sacar|compactar|reorganizar|limpiar|quitar|simplificar"
                 r"|\brenam|\bmoved?\b|\bextract|clean ?up|simplif|polish|consolidat|restructur|deprecat", a):
        return "refactor" if L > 0 else "chore"
    if L > 0 and Lt >= 0.8 * L or (L > 0 and re.search(r"\btests?\b", a)):
        return "test"
    if re.search(r"skill|claude|agente|mcp|config|gitignore|gradle|build|dependenc|actualizar|justfile|script|sandbox"
                 r"|\bmaven\b|\bpom\b|\bivy\b|\bant\b|\bupgrade|\bbump", a):
        return "chore"
    if L == 0 and re.search(r"doc|pendiente|todo|readme|tarea|anotar|\.md|texto", a):
        return "docs"
    if Lt == 0 and re.search(r"^(javadoc|documentation|docs?\b)|\bjavadoc\b|reference doc", a):
        return "docs"
    if L == 0:
        return "chore"
    return "feat"


# ---------------------------------------------------------------------------
# Sesiones
# ---------------------------------------------------------------------------
class Generador:
    def __init__(self, r, issue, fecha_ms):
        self.r, self.issue = r, issue
        d = dt.datetime.fromtimestamp(fecha_ms / 1000)
        self.era = 0 if d < dt.datetime(2026, 5, 1) else 1 if d < dt.datetime(2026, 11, 1) else 2
        self.items = []     # (linea sin tiempos, hueco después en ms)
        self.vuelta = 0

    def modelo_fase(self):
        r = self.r
        if self.era == 0:
            return r.choices(["claude-opus-4-8[1m]", "claude-sonnet-4-6"], [3, 2])[0]
        if self.era == 1:
            return r.choices(["claude-opus-5-5", "claude-sonnet-5-5"], [3, 2])[0]
        return r.choices(["claude-fable-5-1", "claude-opus-5-5", "claude-sonnet-5-5"], [3, 2, 1])[0]

    def modelo_siguiente(self):
        return "claude-sonnet-4-6" if self.era == 0 else "claude-sonnet-5-5"

    def modelo_opus(self):
        return "claude-opus-4-8[1m]" if self.era == 0 else "claude-opus-5-5"

    def sesion(self, fase, nombre, donde, modelo, escala, timeout=False):
        r = self.r
        turnos = max(3, round(r.lognormal(math.log(8 * escala), 0.45)))
        salida = round(turnos * r.lognormal(math.log(260), 0.35))
        cache_leida = round(turnos * r.lognormal(math.log(22000), 0.3))
        cache_escrita = round(cache_leida * r.lognormal(math.log(0.12), 0.5))
        entrada = round(turnos * r.lognormal(math.log(1.2), 0.6)) + 6
        razon = round(salida * r.lognormal(math.log(0.15), 0.7))
        subs = 1 + r.poisson(0.8) if r.random() < 0.18 * min(escala, 3) else 0
        p = PRECIOS[modelo]
        coste = (entrada * p[0] + salida * p[1] + cache_leida * p[2] + cache_escrita * p[3]) / 1e6
        modelos = {modelo: {"coste_usd": coste, "entrada": entrada, "salida": salida,
                            "cache_leida": cache_leida, "cache_escrita": cache_escrita}}
        if subs:
            sm = "claude-haiku-4-5-20251001" if self.era == 0 else r.choice(["claude-haiku-4-5-20251001", "claude-sonnet-5-5"])
            q = PRECIOS[sm]
            s2 = {"entrada": subs * 20, "salida": subs * 1800, "cache_leida": subs * 90000, "cache_escrita": subs * 15000}
            c2 = (s2["entrada"] * q[0] + s2["salida"] * q[1] + s2["cache_leida"] * q[2] + s2["cache_escrita"] * q[3]) / 1e6
            if sm in modelos:   # mismo modelo que la sesión: se suma
                for k, v in s2.items():
                    modelos[sm][k] += v
                modelos[sm]["coste_usd"] += c2
            else:
                modelos[sm] = {"coste_usd": c2, **s2}
        coste = sum(m["coste_usd"] for m in modelos.values())
        dur_api = round(turnos * r.lognormal(math.log(3600), 0.4) + salida * 9)
        dur_claude = round(dur_api * (1.1 + r.random() * 0.6))
        dur = round(dur_claude + (r.lognormal(math.log(9000), 0.3) if donde == "sandbox" else 400))
        l = {"issue": self.issue, "vuelta": self.vuelta, "fase": fase, "sesion": nombre, "donde": donde,
             "session_id": r.uuid(), "rc": 0, "resultado": "success", "error": False, "duracion_ms": dur,
             "duracion_claude_ms": dur_claude, "duracion_api_ms": dur_api, "turnos": turnos,
             "tokens": {"entrada": entrada, "salida": salida, "cache_leida": cache_leida,
                        "cache_escrita": cache_escrita, "razonamiento": razon},
             "modelos": modelos, "coste_usd": coste, "subagentes": subs,
             "permisos_denegados": 1 + r.poisson(0.5) if r.random() < 0.06 else 0}
        if timeout:
            l.update({"rc": 124, "resultado": "timeout", "error": True, "duracion_ms": 7_200_000,
                      "duracion_claude_ms": None, "duracion_api_ms": None, "turnos": None, "tokens": None,
                      "modelos": None, "coste_usd": None, "subagentes": None, "permisos_denegados": None})
        self.items.append([l, round(r.lognormal(math.log(20000), 0.8))])
        return l

    def red(self, fase, dentro=False):
        r = self.r
        ok = r.random() > 0.08
        l = {"issue": self.issue, "vuelta": self.vuelta, "fase": fase, "sesion": "red de seguridad", "donde": "verificar",
             "session_id": None, "rc": 0 if ok else 1, "resultado": "bien" if ok else "mal", "error": not ok,
             "dentro_de_sesion": dentro, "duracion_ms": round(r.lognormal(math.log(70000), 0.25)),
             "duracion_claude_ms": None, "duracion_api_ms": None, "turnos": None, "tokens": None, "modelos": None,
             "coste_usd": None, "subagentes": None, "permisos_denegados": None}
        self.items.append([l, 5000])
        return ok


def generar_sesiones(r, i, tipo, preguntas, ventana_ms, tz):
    """Devuelve las sesiones del issue, colocadas para acabar justo antes de cerrado_ms."""
    L = lineas_issue(i)
    comp = max(0.25, math.sqrt((L + 15) / 160)) * r.lognormal(0, 0.25)  # tamaño del issue
    if tipo in ("docs", "chore"):
        comp *= 0.6
    g = Generador(r, i["issue"], i["cerrado_ms"])
    puede_timeout = ventana_ms > 8 * 3_600_000
    espera_ms = 0
    if preguntas:
        g.vuelta += 1
        g.sesion("Humano", "siguiente-fase", "host", g.modelo_siguiente(), 1.2)
        # la persona tarda en contestar
        espera_ms = round(r.lognormal(math.log(min(3 * 3_600_000, ventana_ms * 0.25)), 0.8))
        g.items[-1][1] = espera_ms
        g.vuelta += 1
        g.sesion("Respondido", "dudas-respuestas", "host", g.modelo_opus(), 1.0 + 0.3 * preguntas)
    fases = ["Planeando", "Implementando"]
    if L > 0 and tipo not in ("docs", "chore"):
        fases += ["Creando tests", "Depurando"]
    elif L > 0:
        fases += ["Depurando"]
    for f in fases:
        extra = 0.25 * comp
        if f == "Depurando":
            extra += 0.4 * comp + (0.8 if tipo == "fix" else 0)
        if f == "Creando tests" and (tipo == "test" or lineas_tests(i) > 0.3 * max(L, 1)):
            extra += 0.5
        reps = 1 + r.poisson(extra)
        for _ in range(reps):
            g.vuelta += 1
            g.sesion(f, "siguiente-fase", "host", g.modelo_siguiente(), 1.0)
            escala = ESC[f] * comp * (1.5 if f == "Creando tests" and tipo == "test" else 1)
            timeout = puede_timeout and r.random() < 0.01 * comp
            g.sesion(f, "do-factory-fase-" + slug(f), "sandbox", g.modelo_fase(), escala, timeout)
            if f in ("Implementando", "Depurando") and not timeout and r.random() < 0.7:
                g.red(f, dentro=True)
    g.vuelta += 1
    g.sesion("Terminado", "siguiente-fase", "host", g.modelo_siguiente(), 1.0)
    if not g.red("Terminado"):
        g.vuelta += 1
        g.sesion("Depurando", "do-factory-fase-depurando", "sandbox", g.modelo_fase(), 2 * comp)
        g.red("Terminado")
    # la revisión final de la persona: un hueco antes de cerrar-respuestas
    g.items[-1][1] = round(r.lognormal(math.log(20 * 60_000), 0.9))
    g.vuelta += 1
    g.sesion("Respondido", "cerrar-respuestas", "host", g.modelo_opus(), 1.1)
    g.sesion("Terminado", "fusionar", "host", g.modelo_siguiente(), 0.6)
    g.items[-1][1] = round(r.uniform(20_000, 120_000))   # del final de fusionar al commit

    return colocar(g.items, i["cerrado_ms"], ventana_ms, tz), espera_ms


def colocar(items, cerrado_ms, ventana_ms, tz):
    """Pone los tiempos hacia atrás desde cerrado_ms; si no cabe en la ventana, comprime todo."""
    fuera = [it for it in items if not it[0].get("dentro_de_sesion")]
    total = sum(l["duracion_ms"] + h for l, h in fuera)
    f = min(1.0, 0.9 * ventana_ms / total)
    if f < 1:
        for l, _ in items:
            for k in ("duracion_ms", "duracion_claude_ms", "duracion_api_ms"):
                if l.get(k) is not None:
                    l[k] = max(1000, round(l[k] * f))
        for it in items:
            it[1] = round(it[1] * f)
    t = cerrado_ms
    anterior = None
    for l, h in reversed(items):
        if l.get("dentro_de_sesion"):
            l["_dentro"] = True
            continue
        t -= h + l["duracion_ms"]
        l["inicio_ms"] = t
    # las redes dentro de una sesión: al final de la sesión que las precede
    for k, (l, _) in enumerate(items):
        if l.get("_dentro"):
            del l["_dentro"]
            padre = items[k - 1][0]
            l["duracion_ms"] = min(l["duracion_ms"], padre["duracion_ms"] // 2)
            margen = min(2000, (padre["duracion_ms"] - l["duracion_ms"]) // 2)
            l["inicio_ms"] = padre["inicio_ms"] + padre["duracion_ms"] - l["duracion_ms"] - margen
    out = []
    for l, _ in items:
        orden = {"fecha": iso(l["inicio_ms"], tz), "inicio_ms": l["inicio_ms"]}
        orden.update({k: v for k, v in l.items() if k != "inicio_ms"})
        out.append(orden)
    out.sort(key=lambda l: l["inicio_ms"])
    return out


def resumen_ia(sesiones):
    ia = {"inicio_ms": sesiones[0]["inicio_ms"], "coste_usd": 0.0, "coste_por_modelo": {},
          "coste_por_etapa": {e: 0.0 for e in ETAPAS}, "horas_maquina": 0.0,
          "horas_maquina_por_etapa": {e: 0.0 for e in ETAPAS}, "horas_maquina_por_modelo": {},
          "vueltas": len({l["vuelta"] for l in sesiones}),
          "vueltas_depuracion": len({l["vuelta"] for l in sesiones if l["sesion"] == "do-factory-fase-depurando"}),
          "pregunto_humano": any(l["fase"] == "Humano" for l in sesiones),
          "espera_humano_min": 0.0, "timeouts": sum(1 for l in sesiones if l["resultado"] == "timeout")}
    for k, l in enumerate(sesiones):
        e = etapa_linea(l)
        if l["coste_usd"] is not None:
            ia["coste_usd"] += l["coste_usd"]
            ia["coste_por_etapa"][e] += l["coste_usd"]
            for m, d in l["modelos"].items():
                ia["coste_por_modelo"][m] = ia["coste_por_modelo"].get(m, 0) + d["coste_usd"]
        if not l.get("dentro_de_sesion"):
            h = l["duracion_ms"] / 3_600_000
            ia["horas_maquina"] += h
            ia["horas_maquina_por_etapa"][e] += h
            if l["modelos"]:
                principal = max(l["modelos"], key=lambda m: l["modelos"][m]["coste_usd"])
                ia["horas_maquina_por_modelo"][principal] = ia["horas_maquina_por_modelo"].get(principal, 0) + h
        if l["fase"] == "Humano" and k + 1 < len(sesiones):
            sig = next(s for s in sesiones[k + 1:] if not s.get("dentro_de_sesion"))
            ia["espera_humano_min"] += max(0, sig["inicio_ms"] - (l["inicio_ms"] + l["duracion_ms"])) / 60000
    for k in ("coste_usd", "horas_maquina", "espera_humano_min"):
        ia[k] = round(ia[k], 6)
    for d in ("coste_por_modelo", "coste_por_etapa", "horas_maquina_por_etapa", "horas_maquina_por_modelo"):
        ia[d] = {m: round(v, 6) for m, v in ia[d].items()}
    return ia


# ---------------------------------------------------------------------------
# Calidad
# ---------------------------------------------------------------------------
class Calidad:
    """Estado que evoluciona despacio de un issue al siguiente."""

    def __init__(self, r):
        self.r = r
        self.cob = None
        self.tasa_avisos = 5.5
        self.vuln = {"critica": 0, "alta": 0, "media": 0}
        self.tests_antes = None

    def objetivo(self, c):
        ratio = c["loc_tests"] / max(1, c["loc"]["java"])
        return min(92, max(5, 100 * (1 - math.exp(-0.75 * ratio))))

    def siguiente(self, i, tipo):
        r, c = self.r, i["calidad"]
        obj = self.objetivo(c)
        if self.cob is None:
            self.cob = obj
        mas_tests = c["tests"] - (self.tests_antes if self.tests_antes is not None else c["tests"])
        Lc = sum(i["tamano"]["codigo"].values())
        self.cob += 0.15 * (obj - self.cob) + 0.02 * max(0, mas_tests) - 0.004 * Lc * (lineas_tests(i) == 0) + r.gauss(0, 0.3)
        self.cob = min(97, max(1, self.cob))
        self.tests_antes = c["tests"]

        # avisos de análisis estático por cada 1.000 líneas
        self.tasa_avisos += (-0.6 if tipo == "refactor" else 0.0008 * lineas_issue(i) - 0.02) + r.gauss(0, 0.1)
        self.tasa_avisos = min(9, max(2.5, self.tasa_avisos))

        # vulnerabilidades: aparecen de vez en cuando y se van con un commit de dependencias o de build
        if tipo == "chore" and re.search(r"gradle|dependenc|actualizar|build|versi", i["asunto"].lower()):
            self.vuln = {"critica": 0, "alta": 0, "media": 0}
        elif r.random() < 0.012:
            self.vuln["alta" if r.random() < 0.3 else "media"] += 1

        cob = round(self.cob, 1)
        hist_cob = [0] * 10
        for _ in range(c["ficheros"]):
            hist_cob[min(9, int(100 * r.beta_media(cob / 100, 2.5) // 10))] += 1
        hist_crap, crap = [0] * 7, 0
        for k, n in enumerate(c["complejidad_funciones"]):
            for _ in range(n):
                cc = k + 1 if k < 10 else r.randint(11, 15) if k == 10 else r.randint(16, 20) if k == 11 else round(21 + r.expovariate(1 / 8))
                fc = r.beta_media(cob / 100, 1.2)
                v = cc * cc * (1 - fc) ** 3 + cc
                crap += v > 30
                hist_crap[next((j for j, t in enumerate(TRAMOS_CRAP) if v <= t), len(TRAMOS_CRAP))] += 1
        return {
            "calidad.cobertura": {"java": cob, "ts": 0},
            "calidad.cobertura_ficheros": hist_cob,
            "calidad.funciones_crap": crap,
            "calidad.crap_funciones": hist_crap,
            "calidad.avisos": max(0, round(self.tasa_avisos * c["loc"]["java"] / 1000 + r.gauss(0, 2))),
            "calidad.vulnerabilidades": dict(self.vuln),
        }


# ---------------------------------------------------------------------------
# Programa
# ---------------------------------------------------------------------------
def inventar(D, semilla):
    tz_por_defecto = dt.timezone.utc
    calidad = Calidad(Azar(semilla * 7 + 1))
    anterior_ms = None
    avisos = []
    for i in D["issues"]:
        r = Azar(semilla * 1_000_003 + i["issue"])
        pi = set(i["por_inventar"])
        tz = dt.datetime.fromisoformat(i["fecha"]).tzinfo or tz_por_defecto
        if "tipo" in pi:
            i["tipo"] = inventar_tipo(i)
        tipo = i["tipo"]
        ventana = i["cerrado_ms"] - anterior_ms if anterior_ms is not None else PRIMERA_VENTANA_MS
        if ventana < MIN_VENTANA_MS:
            avisos.append(i["issue"])
        ventana = max(ventana, MIN_VENTANA_MS)
        anterior_ms = i["cerrado_ms"] if anterior_ms is None else max(anterior_ms, i["cerrado_ms"])

        L = lineas_issue(i)
        if "preguntas" in pi:
            p = 0.25 + 0.4 * min(1, L / 800) + (0.1 if tipo == "feat" else 0)   # solo los que tienen hueco para esperar
            preg = 1 + r.poisson(0.3 + L / 1500) if ventana > 3_600_000 and r.random() < p else 0
        else:
            preg = i["preguntas"]
        sesiones, espera = generar_sesiones(r, i, tipo, preg, ventana, tz)
        # la respuesta de la persona tiene que llegar en horario humano (8–23); si no, no preguntó
        if preg and "preguntas" in pi:
            resp = next(l for l in sesiones if l["sesion"] == "dudas-respuestas")
            h = dt.datetime.fromtimestamp(resp["inicio_ms"] / 1000, tz).hour
            if not 8 <= h < 23:
                preg = 0
                r = Azar(semilla * 1_000_003 + i["issue"] + 500_000)
                sesiones, espera = generar_sesiones(r, i, tipo, 0, ventana, tz)
        i["preguntas"] = preg
        i["sesiones"] = sesiones
        i["ia"] = resumen_ia(sesiones)
        for campo, valor in calidad.siguiente(i, tipo).items():
            if campo in pi:
                i["calidad"][campo.split(".", 1)[1]] = valor
        i["inventado"] = sorted(pi)
        i["por_inventar"] = []
    D["datos_inventados"] = True
    D["notas"].append("Datos inventados con inventar_datos.py (semilla %d): los campos de 'inventado' de cada issue." % semilla)
    return avisos


def sin_inventables(i, inventado):
    i = copy.deepcopy(i)
    for k in CAMPOS_INVENTABLES - {"calidad"}:
        i.pop(k, None)
    for p in inventado:
        if p.startswith("calidad."):
            i["calidad"].pop(p.split(".", 1)[1], None)
    return i


def comprobar(D, R):
    errores = []
    for i, ri in zip(D["issues"], R["issues"]):
        n = i["issue"]
        if sin_inventables(i, ri["por_inventar"]) != sin_inventables(ri, ri["por_inventar"]):
            errores.append(f"#{n}: ha cambiado un dato real")
        for k in ("tipo", "preguntas"):
            if k not in ri["por_inventar"] and i[k] != ri[k]:
                errores.append(f"#{n}: ha cambiado {k}, que era real")
        if i["por_inventar"]:
            errores.append(f"#{n}: por_inventar no vacío")
        if i["ia"]["coste_usd"] <= 0:
            errores.append(f"#{n}: coste 0")
        ss = i["sesiones"]
        for l in ss:
            if l["coste_usd"] is not None and abs(l["coste_usd"] - sum(m["coste_usd"] for m in l["modelos"].values())) > 1e-9:
                errores.append(f"#{n}: coste de sesión no cuadra con modelos")
            if l["modelos"]:
                for m, d in l["modelos"].items():
                    p = PRECIOS[m]
                    c = (d["entrada"] * p[0] + d["salida"] * p[1] + d["cache_leida"] * p[2] + d["cache_escrita"] * p[3]) / 1e6
                    if abs(c - d["coste_usd"]) > 1e-9:
                        errores.append(f"#{n}: coste de {m} no cuadra con sus tokens")
        fuera = [l for l in ss if not l.get("dentro_de_sesion")]
        for a, b in zip(fuera, fuera[1:]):
            if a["inicio_ms"] + a["duracion_ms"] > b["inicio_ms"]:
                errores.append(f"#{n}: sesiones solapadas")
        for l in ss:
            if l.get("dentro_de_sesion"):
                padre = max((s for s in fuera if s["inicio_ms"] <= l["inicio_ms"]), key=lambda s: s["inicio_ms"])
                if l["inicio_ms"] + l["duracion_ms"] > padre["inicio_ms"] + padre["duracion_ms"]:
                    errores.append(f"#{n}: red dentro de sesión que se sale de su sesión")
        if fuera[-1]["inicio_ms"] + fuera[-1]["duracion_ms"] > i["cerrado_ms"]:
            errores.append(f"#{n}: acaba después del commit")
        if (i["preguntas"] > 0) != any(l["fase"] == "Humano" for l in ss):
            errores.append(f"#{n}: preguntas no cuadra con las sesiones Humano")
        if resumen_ia(ss) != i["ia"]:
            errores.append(f"#{n}: ia no cuadra con las sesiones")
        c = i["calidad"]
        if sum(c["cobertura_ficheros"]) != c["ficheros"]:
            errores.append(f"#{n}: cobertura_ficheros no suma ficheros")
        if sum(c["crap_funciones"]) != c["funciones"] or c["funciones_crap"] != sum(c["crap_funciones"][4:]):
            errores.append(f"#{n}: histograma de CRAP no cuadra")
        for k in ("tamano_ficheros",):
            if sum(c[k]) != c["ficheros"]:
                errores.append(f"#{n}: {k} no suma")
        for k in ("tamano_funciones", "complejidad_funciones"):
            if sum(c[k]) != c["funciones"]:
                errores.append(f"#{n}: {k} no suma")
    return errores


def resumen(D, avisos_ventana):
    I = D["issues"]
    tot = sum(i["ia"]["coste_usd"] for i in I)
    print(f"Issues: {len(I)}   coste total: {tot:.2f} $   coste medio: {tot / len(I):.2f} $   "
          f"horas de máquina: {sum(i['ia']['horas_maquina'] for i in I):.1f} h")
    print("\nPor talla (líneas de código + tests):")
    for t, _ in TALLAS:
        g = [i for i in I if talla(lineas_issue(i)) == t]
        if g:
            print(f"  {t:2}: {len(g):4} issues   coste medio {sum(i['ia']['coste_usd'] for i in g) / len(g):6.2f} $   "
                  f"máquina media {60 * sum(i['ia']['horas_maquina'] for i in g) / len(g):6.1f} min")
    print("\nPor tipo:")
    tipos = sorted({i["tipo"] for i in I})
    for t in tipos:
        g = [i for i in I if i["tipo"] == t]
        print(f"  {t:9}: {len(g):4} issues   coste medio {sum(i['ia']['coste_usd'] for i in g) / len(g):6.2f} $   "
              f"vueltas de depuración medias {sum(i['ia']['vueltas_depuracion'] for i in g) / len(g):.2f}")
    print("\nCoste por etapa:")
    for e in ETAPAS:
        c = sum(i["ia"]["coste_por_etapa"][e] for i in I)
        print(f"  {e:24}: {c:8.2f} $  ({100 * c / tot:4.1f} %)")
    pregs = [i for i in I if i["preguntas"] > 0]
    print(f"\nIssues que preguntan: {len(pregs)} ({100 * len(pregs) / len(I):.1f} %), "
          f"{sum(i['preguntas'] for i in pregs)} preguntas; timeouts: {sum(i['ia']['timeouts'] for i in I)}")
    print("\nCobertura Java / CRAP>30 / avisos:")
    for k in (0, len(I) // 4, len(I) // 2, 3 * len(I) // 4, len(I) - 1):
        c = I[k]["calidad"]
        print(f"  issue {I[k]['issue']:4} ({I[k]['fecha'][:10]}): cobertura {c['cobertura']['java']:5.1f} %   "
              f"CRAP>30 {100 * c['funciones_crap'] / max(1, c['funciones']):4.1f} %   avisos {c['avisos']}   "
              f"tests/código {c['loc_tests'] / max(1, c['loc']['java']):.2f}")
    if avisos_ventana:
        print(f"\nAviso: {len(avisos_ventana)} commits están a menos de {MIN_VENTANA_MS // 60000} min del anterior; "
              f"su issue dura al menos eso y se solapa con el anterior.")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("fichero")
    ap.add_argument("--semilla", type=int, default=2026)
    a = ap.parse_args()
    base, ext = os.path.splitext(a.fichero)
    reales = base + ".reales" + ext
    if not os.path.exists(reales):
        shutil.copyfile(a.fichero, reales)
        print(f"Copia de los datos reales en {reales}")
    with open(reales, encoding="utf-8") as f:
        R = json.load(f)
    if R.get("datos_inventados"):
        sys.exit(f"{reales} ya tiene datos inventados: no es la copia de los reales")
    D = copy.deepcopy(R)
    avisos = inventar(D, a.semilla)
    errores = comprobar(D, R)
    if errores:
        print(f"{len(errores)} errores, no se escribe nada:", *errores[:40], sep="\n  ")
        sys.exit(1)
    with open(a.fichero, "w", encoding="utf-8") as f:
        json.dump(D, f, ensure_ascii=False)
    print(f"Escrito {a.fichero}; comprobaciones correctas.\n")
    resumen(D, avisos)


if __name__ == "__main__":
    main()
