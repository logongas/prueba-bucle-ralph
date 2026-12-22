#!/usr/bin/env python3
"""Saca de UN commit de un repositorio de git los datos del panel de telemetría.

Uso:
    python3 -I commit_datos.py <carpeta del repositorio> <commit> [--cache <fichero.sqlite>]

Escribe en la salida estándar un objeto JSON con los datos del commit, tratado como
si fuera el commit del squash de un issue (ver
agents_plans/20261220-133209-0-dashboard-telemetria/dashboard-telemetria.md):

  - Del commit (sección 2): issue, tipo, título, fecha, tamaño del cambio
    (añadidas/modificadas/eliminadas, de código y de tests) y preguntas (dudas.md).
  - Del código en ese commit (sección 3): foto de la calidad del producto Java
    (src/main/java, o java/ en la raíz como Tomcat): líneas, tamaño de ficheros y de funciones, complejidad
    ciclomática (aproximada desde el fuente), duplicación (aproximada) y nº de tests.

Lo que no se puede sacar de git (telemetría de la IA: coste, modelos, fases, tiempos,
y de la calidad: cobertura, CRAP, avisos y vulnerabilidades, que necesitan pasar los
tests con JaCoCo) se deja "a cero" y se lista en "por_inventar".

No hace checkout: lee los ficheros con git cat-file, así que no toca la copia de trabajo.
Con --cache guarda las métricas de cada blob (por su sha) para no recalcularlas en
el siguiente commit.
"""
import argparse
import hashlib
import json
import os
import re
import sqlite3
import subprocess
import sys

# ---------------------------------------------------------------------------
# Configuración
# ---------------------------------------------------------------------------
EXT_TAMANO = (".java", ".xml", ".html")           # ficheros que cuentan en el tamaño del issue
EXCLUIDOS = ("agents_plans/", "agents_wiki/")     # no son producto
MAIN_JAVA = "src/main/java/"
TEST_JAVA = "src/test/java/"
# Layout sin Maven (p. ej. Apache Tomcat): el código en java/ y los tests en test/, en la raíz
RAIZ_MAIN_JAVA = "java/"
RAIZ_TEST = "test/"
FASES = ["Planeando", "Implementando", "Creando tests", "Depurando"]
ETAPAS = FASES + ["decidir la fase", "leer las respuestas", "leer la revisión final", "fusionar", "verificación"]

# Tramos de los histogramas (los de datos-5.js)
TRAMOS_FUNCION = [5, 10, 20, 30, 50, 100]
TRAMOS_FICHERO = [50, 100, 200, 300, 500, 1000]
VENTANA_DUP = 8          # líneas normalizadas seguidas que tienen que repetirse para contar como duplicadas

RE_ASUNTO = re.compile(r"^(\w+)(?:\(#(\d+)\))?!?:\s*(.*)$")
TIPOS = {"feat", "fix", "chore", "docs", "refactor", "test", "style", "perf", "build", "ci", "revert"}
RE_DUDA = re.compile(r"^##\s+D-(\d+)", re.M)


def git(repo, *args, entrada=None):
    r = subprocess.run(["git", "-C", repo, *args], input=entrada, capture_output=True, check=True)
    return r.stdout


def tramo(v, tramos):
    for k, t in enumerate(tramos):
        if v <= t:
            return k
    return len(tramos)


def tramo_cc(c):
    return c - 1 if c <= 10 else 10 if c <= 15 else 11 if c <= 20 else 12


# ---------------------------------------------------------------------------
# Datos del commit
# ---------------------------------------------------------------------------
def datos_commit(repo, sha):
    sep = "\x1f"
    out = git(repo, "show", "-s", f"--format=%H{sep}%P{sep}%an{sep}%ae{sep}%ct{sep}%cI{sep}%s{sep}%b", sha).decode("utf-8", "replace")
    h, padres, autor, email, ct, ciso, asunto, cuerpo = out.split(sep, 7)
    padres = padres.split()
    m = RE_ASUNTO.match(asunto.strip())
    tipo, num, titulo = (m.group(1).lower(), int(m.group(2)) if m.group(2) else None, m.group(3)) if m else (None, None, asunto.strip())
    if tipo not in TIPOS:                       # «skills: ...» no es un tipo: el asunto entero es el título
        tipo, titulo = None, asunto.strip()
    if num is None:
        m2 = re.search(r"#(\d+)", asunto)
        num = int(m2.group(1)) if m2 else None
    return {
        "commit": h, "padre": padres[0] if padres else None, "merge": len(padres) > 1,
        "autor": autor, "fecha": ciso, "cerrado_ms": int(ct) * 1000,
        "asunto": asunto.strip(), "cuerpo": cuerpo.strip(),
        "numero_issue": num, "tipo": tipo, "titulo": titulo,
    }


def clase_fichero(ruta):
    """'codigo', 'tests' o None si no cuenta en el tamaño."""
    if ruta.startswith(EXCLUIDOS) or not ruta.endswith(EXT_TAMANO):
        return None
    if "src/test/" in ruta or ruta.startswith(RAIZ_TEST):
        return "tests"
    return "codigo"


def tamano_cambio(repo, sha, padre):
    base = padre or git(repo, "hash-object", "-t", "tree", "/dev/null").decode().strip()
    diff = git(repo, "diff", "--no-ext-diff", "--no-color", "-M", "--unified=0", base, sha).decode("utf-8", "replace")
    tam = {k: {"anadidas": 0, "modificadas": 0, "eliminadas": 0} for k in ("codigo", "tests")}
    ficheros, por_fichero, actual = 0, [], None
    extensiones = {}
    for linea in diff.splitlines():
        if linea.startswith("diff --git "):
            partes = linea.split(" b/", 1)
            ruta = partes[1] if len(partes) == 2 else ""
            clase = clase_fichero(ruta)
            actual = {"ruta": ruta, "clase": clase, "anadidas": 0, "modificadas": 0, "eliminadas": 0} if clase else None
            if actual:
                ficheros += 1
                por_fichero.append(actual)
                ext = os.path.splitext(ruta)[1]
                extensiones[ext] = extensiones.get(ext, 0) + 1
        elif linea.startswith("@@") and actual:
            m = re.match(r"@@ -\d+(?:,(\d+))? \+\d+(?:,(\d+))? @@", linea)
            a = int(m.group(1)) if m.group(1) is not None else 1
            b = int(m.group(2)) if m.group(2) is not None else 1
            mod = min(a, b)
            actual["modificadas"] += mod
            actual["anadidas"] += b - mod
            actual["eliminadas"] += a - mod
            t = tam[actual["clase"]]
            t["modificadas"] += mod
            t["anadidas"] += b - mod
            t["eliminadas"] += a - mod
    # ficheros tocados (todos, aunque no cuenten) para dar contexto a quien invente
    todos = git(repo, "diff", "--name-only", "-M", base, sha).decode("utf-8", "replace").split()
    return {"ficheros": ficheros, **tam}, por_fichero, todos


def preguntas(repo, sha, tocados):
    """Dudas ## D-nn distintas de los dudas.md de agents_plans que toca el commit."""
    dudas = set()
    for ruta in tocados:
        if ruta.startswith("agents_plans/") and ruta.endswith("dudas.md"):
            try:
                texto = git(repo, "show", f"{sha}:{ruta}").decode("utf-8", "replace")
            except subprocess.CalledProcessError:
                continue
            dudas.update((ruta, d) for d in RE_DUDA.findall(texto))
    return len(dudas)


# ---------------------------------------------------------------------------
# Análisis del fuente Java (aproximado, sin JavaParser)
# ---------------------------------------------------------------------------
RE_CONTROL = re.compile(r"\b(if|for|while|switch|catch|synchronized|try|do|else|return|new|throw)\b")
RE_TIPO = re.compile(r"\b(class|interface|enum|record)\b")
RE_DECISION = re.compile(r"\b(if|for|while|case|catch)\b|&&|\|\||\?(?![>,?\s]*(?:extends|super)\b)(?![\s>,])")


def quitar_comentarios(src):
    """Cambia comentarios, cadenas y caracteres por espacios, conservando los saltos de línea."""
    out, i, n = [], 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            out.append(" " * (j - i)); i = j
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2)
            j = n if j < 0 else j + 2
            out.append(re.sub(r"[^\n]", " ", src[i:j])); i = j
        elif src.startswith('"""', i):
            j = src.find('"""', i + 3)
            j = n if j < 0 else j + 3
            out.append('""' + re.sub(r"[^\n]", " ", src[i + 2:j - 1]) + '"'); i = j
        elif c in "\"'":
            j = i + 1
            while j < n and src[j] != c and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            j = min(j + 1, n)
            out.append(c + " " * max(0, j - i - 2) + (c if j - i >= 2 else "")); i = j
        else:
            out.append(c); i += 1
    return "".join(out)


def analizar_java(src):
    """Devuelve líneas de código del fichero, y de cada método o constructor sus líneas y su complejidad."""
    limpio = quitar_comentarios(src)
    lineas = limpio.split("\n")
    loc = sum(1 for l in lineas if l.strip())
    metodos = []
    pila = []                 # tipo de cada bloque abierto: 'clase', 'metodo', 'otro'
    inicio_metodo = []        # (posición de '{', línea de la cabecera)
    cabecera_ini = 0          # dónde empieza la cabecera del bloque actual
    paren = 0
    for i, c in enumerate(limpio):
        if c == "(":
            paren += 1
        elif c == ")":
            paren = max(0, paren - 1)
        elif c == ";" and paren == 0:
            cabecera_ini = i + 1
        elif c == "{":
            cab = limpio[cabecera_ini:i].strip()
            cab1 = re.sub(r"@\w+(\.\w+)*(\s*\([^()]*\))?", " ", cab).strip()     # quita anotaciones
            if RE_TIPO.search(cab1) or re.search(r"\bnew\s+[\w.<>\[\], ?]+\([^;]*\)\s*$", cab1):
                tipo = "clase"
            elif (not pila or pila[-1] == "clase") and re.search(r"\)\s*(throws\s+[\w.<>, ]+)?$", cab1) \
                    and not RE_CONTROL.match(cab1) and "->" not in cab1 and "=" not in cab1.split("(")[0]:
                tipo = "metodo"
            else:
                tipo = "otro"
            pila.append(tipo)
            if tipo == "metodo":
                linea_cab = limpio.count("\n", 0, cabecera_ini + (len(limpio[cabecera_ini:i]) - len(limpio[cabecera_ini:i].lstrip())))
                inicio_metodo.append((i, linea_cab))
            cabecera_ini = i + 1
        elif c == "}":
            tipo = pila.pop() if pila else "otro"
            if tipo == "metodo" and inicio_metodo:
                ini, lcab = inicio_metodo.pop()
                cuerpo = limpio[ini:i + 1]
                lfin = limpio.count("\n", 0, i)
                n_lineas = sum(1 for l in lineas[lcab:lfin + 1] if l.strip())
                cc = 1 + len(RE_DECISION.findall(cuerpo))
                metodos.append({"lineas": n_lineas, "cc": cc})
            cabecera_ini = i + 1
    return loc, metodos


def ventanas_dup(src):
    """Hashes de las ventanas de VENTANA_DUP líneas normalizadas seguidas (para la duplicación)."""
    norm = [re.sub(r"\s+", "", l) for l in quitar_comentarios(src).split("\n")]
    norm = [l for l in norm if l and l not in ("{", "}", "};", ")", ");") and not l.startswith(("import", "package"))]
    return [int(hashlib.blake2b("\n".join(norm[k:k + VENTANA_DUP]).encode(), digest_size=8).hexdigest(), 16) >> 1
            for k in range(0, max(0, len(norm) - VENTANA_DUP + 1))], len(norm)


def contar_tests(src):
    src = quitar_comentarios(src)
    n = len(re.findall(r"@(Test|ParameterizedTest|RepeatedTest|Property|Example|TestFactory|TestTemplate)\b", src))
    if n == 0:  # JUnit 3 (p. ej. Tomcat antiguo): métodos public void testXxx() sin anotación
        n = len(re.findall(r"\bpublic\s+void\s+test\w*\s*\(", src))
    return n


def lineas_no_vacias(src):
    return sum(1 for l in src.split("\n") if l.strip())


class Cache:
    def __init__(self, ruta):
        self.db = None
        if ruta:
            self.db = sqlite3.connect(ruta, timeout=60)
            self.db.execute("CREATE TABLE IF NOT EXISTS blob (sha TEXT, clase TEXT, datos TEXT, PRIMARY KEY (sha, clase))")

    def get(self, sha, clase):
        if not self.db:
            return None
        r = self.db.execute("SELECT datos FROM blob WHERE sha=? AND clase=?", (sha, clase)).fetchone()
        return json.loads(r[0]) if r else None

    def put(self, sha, clase, datos):
        if self.db:
            self.db.execute("INSERT OR REPLACE INTO blob VALUES (?,?,?)", (sha, clase, json.dumps(datos)))

    def cerrar(self):
        if self.db:
            self.db.commit(); self.db.close()


def leer_blobs(repo, shas):
    """Lee varios blobs de una vez con git cat-file --batch."""
    if not shas:
        return {}
    out = git(repo, "cat-file", "--batch", entrada=("\n".join(shas) + "\n").encode())
    res, i = {}, 0
    for sha in shas:
        nl = out.index(b"\n", i)
        cab = out[i:nl].split()
        tam = int(cab[2])
        res[sha] = out[nl + 1:nl + 1 + tam].decode("utf-8", "replace")
        i = nl + 1 + tam + 1
    return res


def clase_foto(ruta):
    if ruta.startswith(EXCLUIDOS):
        return None
    if ruta.endswith(".java"):
        if MAIN_JAVA in ruta or ruta.startswith(RAIZ_MAIN_JAVA):
            return "main"
        if TEST_JAVA in ruta or ruta.startswith(RAIZ_TEST):
            return "test"
        return None
    if ruta.endswith(".md"):
        return "md"
    if ruta.endswith((".xml", ".html")):
        return "otros"
    return None


def calidad(repo, sha, cache):
    arbol = git(repo, "ls-tree", "-r", "--full-tree", sha).decode("utf-8", "replace")
    ficheros = []
    for l in arbol.splitlines():
        meta, ruta = l.split("\t", 1)
        _, tipo, blob = meta.split()
        clase = clase_foto(ruta) if tipo == "blob" else None
        if clase:
            ficheros.append((ruta, blob, clase))
    datos, faltan = {}, []
    for ruta, blob, clase in ficheros:
        d = cache.get(blob, clase)
        if d is None:
            faltan.append((blob, clase))
        else:
            datos[(blob, clase)] = d
    textos = leer_blobs(repo, sorted({b for b, _ in faltan}))
    for blob, clase in faltan:
        src = textos[blob]
        if clase == "main":
            loc, metodos = analizar_java(src)
            vent, nnorm = ventanas_dup(src)
            d = {"loc": loc, "metodos": metodos, "ventanas": vent, "norm": nnorm}
        elif clase == "test":
            loc, _ = analizar_java(src)
            d = {"loc": loc, "tests": contar_tests(src)}
        else:
            d = {"loc": lineas_no_vacias(src)}
        cache.put(blob, clase, d)
        datos[(blob, clase)] = d

    main = [datos[(b, c)] for _, b, c in ficheros if c == "main"]
    test = [datos[(b, c)] for _, b, c in ficheros if c == "test"]
    loc_java = sum(d["loc"] for d in main)
    metodos = [m for d in main for m in d["metodos"]]
    hist_fich, hist_fun, hist_cc = [0] * 7, [0] * 7, [0] * 13
    for d in main:
        hist_fich[tramo(d["loc"], TRAMOS_FICHERO)] += 1
    for m in metodos:
        hist_fun[tramo(m["lineas"], TRAMOS_FUNCION)] += 1
        hist_cc[tramo_cc(m["cc"])] += 1
    # Duplicación: ventanas que ya habían salido antes (en el orden del árbol); cada una aporta sus líneas nuevas
    vistas, dup_lineas, total_norm = set(), 0, 0
    for d in main:
        total_norm += d["norm"]
        cubiertas = -1
        for k, h in enumerate(d["ventanas"]):
            if h in vistas:
                dup_lineas += min(VENTANA_DUP, k + VENTANA_DUP - 1 - cubiertas)
                cubiertas = k + VENTANA_DUP - 1
            else:
                vistas.add(h)
    return {
        "loc": {"java": loc_java, "ts": 0},
        "loc_tests": sum(d["loc"] for d in test),
        "loc_markdown": sum(datos[(b, c)]["loc"] for _, b, c in ficheros if c == "md"),
        "loc_otros": sum(datos[(b, c)]["loc"] for _, b, c in ficheros if c == "otros"),
        "tests": sum(d["tests"] for d in test),
        "ficheros": len(main),
        "ficheros_test": len(test),
        "tamano_fichero_media": round(loc_java / len(main), 1) if main else 0,
        "tamano_ficheros": hist_fich,
        "funciones": len(metodos),
        "tamano_funcion_media": round(sum(m["lineas"] for m in metodos) / len(metodos), 1) if metodos else 0,
        "tamano_funciones": hist_fun,
        "complejidad_media": round(sum(m["cc"] for m in metodos) / len(metodos), 2) if metodos else 0,
        "complejidad_funciones": hist_cc,
        "duplicacion_pct": round(100 * dup_lineas / total_norm, 2) if total_norm else 0,
        # --- No se pueden sacar sin pasar los tests con JaCoCo ni analizadores: a cero ---
        "cobertura": {"java": 0, "ts": 0},
        "cobertura_ficheros": [0] * 10,
        "funciones_crap": 0,
        "crap_funciones": [0] * 7,
        "avisos": 0,
        "vulnerabilidades": {"critica": 0, "alta": 0, "media": 0},
    }


def ia_a_cero():
    """Resumen de la telemetría del issue: no está en git, queda a cero."""
    return {
        "inicio_ms": 0,
        "coste_usd": 0,
        "coste_por_modelo": {},
        "coste_por_etapa": {e: 0 for e in ETAPAS},
        "horas_maquina": 0,
        "horas_maquina_por_etapa": {e: 0 for e in ETAPAS},
        "horas_maquina_por_modelo": {},
        "vueltas": 0,
        "vueltas_depuracion": 0,
        "pregunto_humano": False,
        "espera_humano_min": 0,
        "timeouts": 0,
    }


POR_INVENTAR = [
    "ia", "sesiones",
    "calidad.cobertura", "calidad.cobertura_ficheros", "calidad.funciones_crap", "calidad.crap_funciones",
    "calidad.avisos", "calidad.vulnerabilidades",
]


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("repo")
    ap.add_argument("commit")
    ap.add_argument("--cache", help="fichero sqlite con las métricas de cada blob")
    a = ap.parse_args()
    repo = os.path.abspath(a.repo)
    cache = Cache(a.cache)
    try:
        c = datos_commit(repo, a.commit)
        tam, por_fichero, tocados = tamano_cambio(repo, c["commit"], c["padre"])
        c["tamano"] = tam
        c["ficheros_cambiados"] = por_fichero
        c["ficheros_tocados"] = len(tocados)
        c["preguntas"] = preguntas(repo, c["commit"], tocados)
        c["calidad"] = calidad(repo, c["commit"], cache)
        c["ia"] = ia_a_cero()
        c["sesiones"] = []
        c["por_inventar"] = POR_INVENTAR + (["preguntas"] if c["preguntas"] == 0 else []) + (["tipo"] if c["tipo"] is None else [])
    finally:
        cache.cerrar()
    json.dump(c, sys.stdout, ensure_ascii=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
