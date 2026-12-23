#!/usr/bin/env python3
"""Progreso de un plan de /do-plan-aplicar, para enseñarlo en el comentario de un issue.

Uso: progreso.py empezar|vigilar|acabar

  empezar  crea el comentario del issue y apunta su id y lo demás en $RUNNER_TEMP. Si no hay progreso
           que enseñar no crea nada, y entonces vigilar y acabar no hacen nada.
  vigilar  cada pocos segundos mira los ficheros del plan y, si el texto ha cambiado, edita el
           comentario. Se deja en segundo plano; lo para acabar.
  acabar   para al vigilante, espera a que termine y hace la última edición. No hace falta que el
           vigilante haya llegado a arrancar ni que siga vivo.

Variables de entorno:
  RUNNER_TEMP        Las tres. Carpeta de los ficheros progreso.json, .parar y .cerrojo.
  GH_TOKEN           Las tres. Lo usa gh. Necesita poder escribir en issues.
  FICHERO_PROMPT     empezar. Fichero con el prompt.
  CARPETA_PROYECTO   empezar. Carpeta de la rama de trabajo.
  NUMERO_ISSUE       empezar. Número del issue. Vacío: no hay progreso.
  GITHUB_REPOSITORY  empezar. La pone GitHub.
  GITHUB_SERVER_URL, GITHUB_RUN_ID
                     empezar. Las pone GitHub. Sin ellas no se enlaza la ejecución.
  INTERVALO_PROGRESO vigilar y acabar. Segundos entre dos miradas. Opcional: 10.

El progreso nunca estropea el trabajo: las tres órdenes acaban bien aunque fallen GitHub o la lectura
del plan; se avisa en el log, en el que no sale nada del prompt, y se vuelve a intentar.

El comentario es público y los ficheros salen de una rama en la que Claude está escribiendo: solo se
leen los que, resueltos los enlaces simbólicos, están dentro de la carpeta del proyecto, y eso se
comprueba cada vez que se leen.
"""

import fcntl
import json
import os
import re
import signal
import subprocess
import sys
import time
from typing import List, NamedTuple, Optional

PENDIENTE, HECHA, FALLIDA = " ", "✅", "❌"
CUADROS = 20
ANCHO_CERO = "\u200b"
MAXIMO_COMENTARIO = 65536  # caracteres que admite GitHub
INTERVALO = 10.0
PLAZO_GH = 30  # segundos que se espera a gh
PLAZO_VIGILANTE = 2 * PLAZO_GH  # segundos que acabar espera a que pare el vigilante
INTENTOS_AL_ACABAR = 3

ORDEN = re.compile(r"(?<![\w-])/do-plan-aplicar(?![\w-])")
# Lo que separa una ruta del texto que la rodea: espacios, comillas, paréntesis, comas...
SEPARADORES = re.compile(r"""[\s"'`()\[\]<>{},;|*«»“”‘’]+""")
CHECK = re.compile(r"^ {0,3}[-*+][ \t]+\[([ xX✅❌])\](?:[ \t]+(.*))?$")
VALLA = re.compile(r"^[ \t]*(`{3,}|~{3,})(.*)$")
TITULO = re.compile(r"^#[ \t]+(.*?)(?:[ \t]+#+)?[ \t]*$")
# Un código en línea, un enlace o imagen de Markdown, o una arroba.
TROZO = re.compile(
    r"(?P<codigo>(?<!`)(?P<comillas>`+)(?!`).*?(?<!`)(?P=comillas)(?!`))"
    r"|(?P<enlace>(?P<imagen>!?)\[(?P<texto>(?:[^\[\]]|\[(?:[^\[\]]|\[[^\[\]]*\])*\](?:\([^()]*\))?)*)\]"
    r"\(\s*(?P<destino><[^<>]*>|(?:[^()\s]|\([^()\s]*\))*)"
    r"""(?:\s+(?:"[^"]*"|'[^']*'))?\s*\))"""
    r"|(?P<arroba>@)"
)
# Con esquema (http:, mailto:...) o //servidor. Lo demás es relativo al repositorio.
ABSOLUTO = re.compile(r"^<?(?:[A-Za-z][A-Za-z0-9+.-]+:|//)")


class Tarea(NamedTuple):
    estado: str  # PENDIENTE, HECHA o FALLIDA
    texto: str  # como está en el fichero, sin limpiar


class Fase(NamedTuple):
    titulo: Optional[str]  # None en las tareas que están en el propio plan
    tareas: List[Tarea]


def _dentro(ruta, proyecto):
    """La ruta real del fichero, o None si no es un fichero de dentro de la carpeta del proyecto."""
    try:
        raiz = os.path.realpath(proyecto)
        real = os.path.realpath(ruta)
        if os.path.commonpath([raiz, real]) != raiz or not os.path.isfile(real):
            return None
    except (OSError, ValueError):
        return None
    return real


def _ruta_en_prompt(prompt):
    """La primera ruta de un .md que hay después de /do-plan-aplicar, o None."""
    orden = ORDEN.search(prompt)
    if not orden:
        return None
    for trozo in SEPARADORES.split(prompt[orden.end():]):
        # Sin la puntuación de la frase ni la @ con la que Claude Code cita un fichero.
        trozo = trozo.rstrip(".:!?").lstrip("@:=")
        if trozo.endswith(".md") and os.path.basename(trozo) != ".md":
            return trozo
    return None


def _lineas(ruta):
    """Las líneas del fichero que no son de la cabecera ni de un bloque de código."""
    with open(ruta, encoding="utf-8-sig") as fichero:
        lineas = fichero.read().split("\n")
    if lineas[0].rstrip() == "---":
        for i in range(1, len(lineas)):
            if lineas[i].rstrip() == "---":
                lineas = lineas[i + 1:]
                break
    valla = None  # la que ha abierto el bloque en el que se está
    for linea in lineas:
        marca = VALLA.match(linea)
        if valla:
            # Cierra una del mismo carácter, al menos igual de larga y sin nada detrás.
            if marca and marca[1].startswith(valla) and not marca[2].strip():
                valla = None
        elif marca and not (marca[1][0] == "`" and "`" in marca[2]):
            valla = marca[1]
        else:
            yield linea


def _leer_fichero(ruta):
    """El primer título (o None) y las tareas de un fichero."""
    titulo, tareas = None, []
    for linea in _lineas(ruta):
        check = CHECK.match(linea)
        if check:
            estado = HECHA if check[1] in "xX" else check[1]
            tareas.append(Tarea(estado, (check[2] or "").strip()))
        elif titulo is None:
            encontrado = TITULO.match(linea)
            if encontrado:
                titulo = encontrado[1]
    return titulo, tareas


def leer_plan(ruta, proyecto):
    """Las fases con tareas del plan, en orden: primero las del propio plan y luego X-001.md...

    Devuelve [] si no hay ningún check. Lanza OSError o UnicodeError si el plan o una de sus fases
    no se puede leer en este momento. Las fases que salen del proyecto se ignoran.
    """
    real = _dentro(ruta, proyecto)
    if real is None:
        raise OSError("el plan ya no es un fichero de dentro del proyecto")
    fases = []
    tareas = _leer_fichero(real)[1]
    if tareas:
        fases.append(Fase(None, tareas))

    carpeta = os.path.dirname(ruta) or "."
    base = os.path.basename(ruta)[:-len(".md")]
    de_fase = re.compile(re.escape(base) + r"-[0-9]{3}\.md")
    for nombre in sorted(os.listdir(carpeta)):
        if not de_fase.fullmatch(nombre):
            continue
        real = _dentro(os.path.join(carpeta, nombre), proyecto)
        if real is None:
            continue
        titulo, tareas = _leer_fichero(real)
        if tareas:
            fases.append(Fase(titulo or nombre[:-len(".md")], tareas))
    return fases


def buscar_plan(prompt, proyecto):
    """La ruta del plan cuyo progreso hay que enseñar, o None si no hay progreso."""
    relativa = _ruta_en_prompt(prompt)
    if relativa is None:
        return None
    ruta = os.path.join(os.path.abspath(proyecto), relativa)
    if _dentro(ruta, proyecto) is None:
        return None
    try:
        return ruta if leer_plan(ruta, proyecto) else None
    except (OSError, UnicodeError):
        return None


def _limpiar(texto):
    """El texto sin enlaces relativos y sin arrobas que avisen a alguien."""
    def cambiar(trozo):
        if trozo["arroba"]:
            return "@" + ANCHO_CERO
        if trozo["codigo"]:
            return trozo["codigo"].replace("@", "@" + ANCHO_CERO)
        dentro = _limpiar(trozo["texto"])
        if not ABSOLUTO.match(trozo["destino"]):
            return dentro
        return "{}[{}]({})".format(trozo["imagen"], dentro, trozo["destino"])

    return TROZO.sub(cambiar, texto)


def _barra(tareas):
    total = len(tareas)
    hechas = sum(t.estado == HECHA for t in tareas)
    llenos = hechas * CUADROS // total
    if any(t.estado == FALLIDA for t in tareas):
        color, llenos = "🟥", max(llenos, 1)
    elif hechas == total:
        color = "🟩"
    else:
        color = "🟨"
    return "{}{} {}/{} {}%".format(
        color * llenos, "⬜" * (CUADROS - llenos), hechas, total, hechas * 100 // total)


def _estado(tareas, terminado):
    for tarea in tareas:
        if tarea.estado == FALLIDA:
            return "**Parado en:** " + _limpiar(tarea.texto)
    pendientes = [t for t in tareas if t.estado == PENDIENTE]
    if not pendientes:
        return "**Todo terminado**"
    if terminado:
        return "**Claude ha terminado con tareas pendientes**"
    return "**Ahora:** " + _limpiar(pendientes[0].texto)


def texto_progreso(fases, terminado, url=None):
    """El texto del comentario.

    fases: lo que devuelve leer_plan, con alguna tarea. terminado: si Claude ya ha acabado.
    url: la de la ejecución; sin ella no se pone el enlace.
    """
    todas = [t for fase in fases for t in fase.tareas]
    lineas = ["### Claude en GitHub Actions", _barra(todas), _estado(todas, terminado)]
    for fase in fases:
        lineas.append("")
        if fase.titulo is not None:
            lineas += ["**{}**".format(_limpiar(fase.titulo)), _barra(fase.tareas)]
        lineas += ["- [{}] {}".format(t.estado, _limpiar(t.texto)) for t in fase.tareas]
    if url:
        lineas += ["", "[Ver la ejecución]({})".format(url)]
    return "\n".join(lineas) + "\n"


# De aquí en adelante, lo que habla con GitHub.


def _avisar(mensaje):
    print("progreso: " + mensaje, flush=True)


def _fichero(nombre):
    return os.path.join(os.environ["RUNNER_TEMP"], "progreso." + nombre)


def _guardar(estado):
    provisional = _fichero("json.nuevo")
    with open(provisional, "w", encoding="utf-8") as fichero:
        json.dump(estado, fichero)
    os.replace(provisional, _fichero("json"))


def _cargar():
    """Lo que ha apuntado empezar, o None si no hay progreso que enseñar."""
    try:
        with open(_fichero("json"), encoding="utf-8") as fichero:
            return json.load(fichero)
    except FileNotFoundError:
        return None


def _intervalo():
    try:
        segundos = float(os.environ.get("INTERVALO_PROGRESO") or INTERVALO)
    except ValueError:
        return INTERVALO
    return segundos if 0 < segundos <= 3600 else INTERVALO


def _gh(metodo, ruta, texto):
    """Manda el texto de un comentario. Devuelve la respuesta, o None si ha fallado."""
    try:
        orden = subprocess.run(
            ["gh", "api", "--method", metodo, ruta, "--input", "-"],
            input=json.dumps({"body": texto}).encode(), capture_output=True, timeout=PLAZO_GH)
        if orden.returncode == 0:
            return json.loads(orden.stdout)
        error = orden.stderr.decode(errors="replace").strip().split("\n")[0][:200]
    except (OSError, ValueError, subprocess.TimeoutExpired) as excepcion:
        error = type(excepcion).__name__
    _avisar("gh ha fallado ({} {}): {}".format(metodo, ruta, error))
    return None


def _recortar(texto, url):
    """El texto, sin las últimas líneas si no cabe en un comentario."""
    if len(texto) <= MAXIMO_COMENTARIO:
        return texto
    cola = "\n\n_La lista no cabe entera en un comentario._\n"
    if url:
        cola += "\n[Ver la ejecución]({})\n".format(url)
    cabe = texto[:MAXIMO_COMENTARIO - len(cola) + 1]
    return cabe[:cabe.rfind("\n")].rstrip() + cola


def _actualizar(estado, terminado):
    """Crea o edita el comentario si hace falta. Devuelve si ha quedado al día."""
    try:
        fases = leer_plan(estado["plan"], estado["proyecto"])
    except (OSError, UnicodeError) as excepcion:
        fases = []
        _avisar("no se puede leer el plan ({})".format(type(excepcion).__name__))
    if not fases:
        # También sin ningún check: puede ser un fichero a medio escribir.
        _avisar("ahora no se ven las tareas del plan")
        return False
    texto = _recortar(texto_progreso(fases, terminado, estado["url"]), estado["url"])
    if texto == estado["texto"]:
        return True

    comentarios = "repos/{}/issues".format(estado["repositorio"])
    if estado["id"] is None:
        respuesta = _gh("POST", "{}/{}/comments".format(comentarios, estado["issue"]), texto)
        identificador = respuesta.get("id") if isinstance(respuesta, dict) else None
        if not isinstance(identificador, int):
            return False
        estado["id"] = identificador
        _avisar("comentario creado")
    elif _gh("PATCH", "{}/comments/{}".format(comentarios, estado["id"]), texto) is None:
        # No se sabe qué ha quedado en GitHub: la próxima vez se edita seguro.
        estado["texto"] = None
        _guardar(estado)
        return False
    else:
        _avisar("comentario actualizado")
    estado["texto"] = texto
    _guardar(estado)
    return True


def empezar():
    # Fuera lo que haya de antes: sin progreso.json, las otras dos órdenes no hacen nada.
    for nombre in ("json", "parar"):
        if os.path.exists(_fichero(nombre)):
            os.remove(_fichero(nombre))

    issue = os.environ.get("NUMERO_ISSUE", "").strip()
    repositorio = os.environ.get("GITHUB_REPOSITORY", "")
    plan = None
    if issue.isdecimal() and repositorio:
        with open(os.environ["FICHERO_PROMPT"], encoding="utf-8", errors="replace") as fichero:
            prompt = fichero.read()
        proyecto = os.path.abspath(os.environ["CARPETA_PROYECTO"])
        plan = buscar_plan(prompt, proyecto)
    if plan is None:
        _avisar("no hay progreso que enseñar")
        return

    servidor = os.environ.get("GITHUB_SERVER_URL")
    ejecucion = os.environ.get("GITHUB_RUN_ID")
    url = None
    if servidor and ejecucion:
        url = "{}/{}/actions/runs/{}".format(servidor, repositorio, ejecucion)
    estado = {"repositorio": repositorio, "issue": issue, "plan": plan, "proyecto": proyecto,
              "url": url, "id": None, "texto": None}
    _guardar(estado)
    # Si no se puede crear ahora, lo intentan vigilar y acabar.
    _actualizar(estado, False)


def vigilar():
    if _cargar() is None:
        return
    # El cerrojo se tiene mientras vive el proceso: así sabe acabar cuándo ha terminado.
    with open(_fichero("cerrojo"), "a+") as cerrojo:
        fcntl.flock(cerrojo, fcntl.LOCK_EX)
        cerrojo.truncate(0)
        cerrojo.write(str(os.getpid()))
        cerrojo.flush()
        intervalo = _intervalo()
        while not os.path.exists(_fichero("parar")):
            try:
                estado = _cargar()
                if estado is None:
                    return
                _actualizar(estado, False)
            except Exception as excepcion:  # una vuelta mala no para al vigilante
                _avisar("error inesperado ({})".format(type(excepcion).__name__))
            siguiente = time.monotonic() + intervalo
            while time.monotonic() < siguiente and not os.path.exists(_fichero("parar")):
                time.sleep(min(0.2, intervalo))


def _esperar_al_vigilante(cerrojo):
    """Toma el cerrojo. Si el vigilante no lo suelta a tiempo, lo mata."""
    plazo = time.monotonic() + PLAZO_VIGILANTE
    while True:
        try:
            fcntl.flock(cerrojo, fcntl.LOCK_EX | fcntl.LOCK_NB)
            return
        except BlockingIOError:
            if time.monotonic() > plazo:
                break
            time.sleep(0.05)
    _avisar("el vigilante no para: se le mata")
    cerrojo.seek(0)
    pid = cerrojo.read().strip()
    if pid.isdecimal() and int(pid) > 1:
        os.kill(int(pid), signal.SIGKILL)
    fcntl.flock(cerrojo, fcntl.LOCK_EX)


def acabar():
    if _cargar() is None:
        return
    with open(_fichero("parar"), "w"):
        pass
    # Con el cerrojo tomado, ninguna edición atrasada puede pisar la última.
    with open(_fichero("cerrojo"), "a+") as cerrojo:
        _esperar_al_vigilante(cerrojo)
        estado = _cargar()
        for intento in range(INTENTOS_AL_ACABAR):
            if intento:
                time.sleep(min(_intervalo(), 5))
            if _actualizar(estado, True):
                return
        _avisar("el comentario se queda sin la última actualización")


def main(argumentos):
    ordenes = {"empezar": empezar, "vigilar": vigilar, "acabar": acabar}
    if len(argumentos) != 1 or argumentos[0] not in ordenes:
        print("Uso: progreso.py empezar|vigilar|acabar", file=sys.stderr)
        return 2
    try:
        ordenes[argumentos[0]]()
    except Exception as excepcion:  # sin la traza ni el mensaje, que pueden llevar algo del prompt
        _avisar("{} no ha podido ({})".format(argumentos[0], type(excepcion).__name__))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
