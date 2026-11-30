#!/usr/bin/env bash
# Todo lo del issue, en el idioma de la fábrica: su estado, sus comentarios, las
# rondas de Humano y lo que ha respondido la persona, si hay un agente
# trabajando en él, y cerrarlo. Es la única pieza que sabe cómo se guarda cada
# cosa en GitHub; el bucle, los scripts y los skills le preguntan a él.
# El uso, en ayuda() (al final) o con --help.
#
# Cómo se guarda (nadie más lo sabe):
#   - El estado es la columna del tablero (campo Status del proyecto). Sin
#     tarjeta, o con la tarjeta sin columna, el issue está en Backlog: ante la
#     duda, la fábrica no lo coge. Solo la persona lo pasa de Backlog a Pendiente
#     («listo para la fábrica»), moviendo la tarjeta; mover tarjetas exige permiso
#     de escritura en el proyecto.
#   - El issue status de GitHub (Backlog, Todo, In progress, In review...) es un
#     reflejo del estado: lo pone «mover» (y «sincronizar» en Backlog, Pendiente
#     y Respondido) según la tabla de status_de. El tablero manda: si falla el
#     status, se avisa y se sigue. Al cerrar, Done o Not planned lo pone GitHub.
#   - «Hay un agente trabajando» es la etiqueta «agente trabajando».
#   - Un comentario es de la fábrica si es de la cuenta dueña del repositorio y
#     empieza por la marca <!-- factory -->. Una ronda de Humano lleva además, en
#     la segunda línea, <!-- factory:humano:TIPO:N:SHA -->, y después «### TÍTULO» y
#     la mención a la persona (la dueña). Las marcas las pone y las quita este
#     script: los textos que recibe y los que devuelve no las llevan. La marca de
#     telemetría (<!-- factory:telemetria -->) es del texto, no de aquí.
#   - Una cuenta «tiene permiso» si tiene write o admin en el repositorio.
#
# Funciona también dentro del sandbox: leer, comentarios, comentar y persona solo
# usan gh, jq y el repositorio de la carpeta actual (sin node, sin
# agents.config.js, sin permiso de proyecto). Las órdenes que tocan el estado leen
# la configuración: solo en el host.
#
# Con --dry-run, las órdenes que escriben no tocan nada: dicen por stderr lo que
# harían y salen con 0. Las que leen lo aceptan y lo ignoran.
#
# Códigos de salida: 0 bien (o «sí»), 1 «no» o «no vale», 2 uso incorrecto, 3 error.
set -Eeuo pipefail
shopt -s inherit_errexit
# Un fallo que nadie ha controlado es un error (3), no un «no» (1). El 2 (uso) se conserva.
trap 'e=$?; [[ $e -eq 2 ]] || e=3; exit "$e"' ERR

# shellcheck source=comun.sh
source "$(dirname "$0")/comun.sh"

readonly PROG="factory/lib/issue_manager.sh"
readonly TRABAJANDO="agente trabajando"
readonly MARCA="<!-- factory -->"
# jq: el texto de un comentario sin la marca de la fábrica ni la de ronda.
readonly JQ_SIN_MARCAS='def sin_marcas: gsub("\r"; "") | split("\n")
  | if .[0] == "<!-- factory -->" then .[1:] else . end
  | if ((.[0] // "") | test("^<!-- factory:humano:")) then .[1:] else . end
  | join("\n");'

# Globales:
#   ORDEN, ARGS, SECO, FICHERO   los argumentos (leer_argumentos)
#   puede_escribir               caché de tiene_permiso
# Y las de lib/comun.sh (PRINCIPAL, UTIL; CONFIG, TABLERO y DUENO, REPO solo en
# las órdenes que los cargan).
declare -A puede_escribir=()

main() {
  leer_argumentos "$@"
  ir_a_principal
  case "$ORDEN" in
    preparar|sincronizar|candidatos|estados|estado|mover|abierto|titulo|leer|comentarios|comentar|persona \
      |abrir-ronda|respuesta|ultimo|editar|trabajando|libre|liberar-todos|cerrar)
      "o_${ORDEN//-/_}" "${ARGS[@]}" ;;
    ""|-h|--help|help) ayuda ;;
    *) uso "orden desconocida: $ORDEN" ;;
  esac
}

# =====================================================================================
# Las órdenes
# =====================================================================================

# --- El repositorio ------------------------------------------------------------------
o_preparar() {
  sin_args "$@"
  if (( SECO )); then seco "se crearía o actualizaría la etiqueta $TRABAJANDO"; return 0; fi
  github label create "$TRABAJANDO" D93F0B "Hay un agente de la fábrica trabajando en este issue ahora mismo"
}

# --- El estado -----------------------------------------------------------------------
# Los issues abiertos sin estado pasan a Backlog, y los de Backlog, Pendiente y Respondido
# tienen el issue status que les toca. Solo escribe lo que cambia. Una línea por
# stdout por cada cambio.
o_sincronizar() {
  sin_args "$@"
  con_tablero
  local abiertos tarjetas n autor e st actual
  abiertos="$(github issue ls)"
  tarjetas="$(tarjetas)"
  while read -r n autor; do
    [[ -n "$n" ]] || continue
    e="$(estado_en "$tarjetas" "$n")"
    if [[ -z "$e" ]]; then
      e=Backlog
      if (( SECO )); then seco "el issue $n pasaría a Backlog en el tablero"
      else kanban item set "$REPO" "$n" Status Backlog; echo "Issue $n en el tablero, en Backlog"; fi
    fi
    [[ "$e" == Backlog || "$e" == Pendiente || "$e" == Respondido ]] || continue
    st="$(status_de "$e")"
    if ! actual="$(github issue status "$n")"; then
      aviso "no se puede leer el issue status del issue $n"; continue
    fi
    [[ "$actual" != "$st" ]] || continue
    if (( SECO )); then seco "el issue $n ($e) pasaría al issue status $st (ahora: ${actual:-ninguno})"; continue; fi
    if github issue set-status "$n" "$st"; then echo "Issue $n ($e): issue status $st"
    else aviso "no se ha podido poner el issue status $st al issue $n"; fi
  done <<<"$abiertos"
}

# Los issues que puede coger la fábrica, del más antiguo al más nuevo, con su
# estado: abiertos, fuera de Backlog (sin estado es Backlog), de un autor con
# permiso y sin bloqueos abiertos. El repositorio es público: cualquiera puede
# abrir un issue y editar su cuerpo cuando quiera, también después de que la
# persona lo pase a Pendiente; con permiso de escritura solo lo editan el autor
# y otros con escritura. Los de Backlog se saltan sin decirlo: son la mayoría.
# Con --issue N, solo ese issue; con --autor LOGIN, solo los de ese autor. Los que
# no pasan el filtro también se saltan sin decirlo (y sin preguntar a GitHub).
o_candidatos() {
  local solo_n="" solo_autor=""
  case "${1:-}" in
    "") ;;
    --issue) args 2 "$@"; numero "$2"; solo_n="$2" ;;
    --autor) args 2 "$@"; [[ -n "$2" ]] || uso "--autor necesita una cuenta"; solo_autor="${2,,}" ;;
    *) uso "candidatos solo admite --issue N o --autor LOGIN" ;;
  esac
  con_tablero
  local abiertos tarjetas n autor b e
  abiertos="$(github issue ls)"
  tarjetas="$(tarjetas)"
  while read -r n autor; do
    [[ -n "$n" ]] || continue
    [[ -z "$solo_n" || "$n" == "$solo_n" ]] || continue
    [[ -z "$solo_autor" || "${autor,,}" == "$solo_autor" ]] || continue
    e="$(estado_en "$tarjetas" "$n")"
    [[ -n "$e" && "$e" != Backlog ]] || continue
    if ! tiene_permiso "$autor"; then
      echo "Issue $n saltado: su autor ($autor) no tiene permiso de escritura en el repositorio" >&2; continue
    fi
    b="$(github issue blockers "$n")"
    if (( b > 0 )); then echo "Issue $n saltado: lo bloquean $b issues abiertos" >&2; continue; fi
    echo "$n $e"
  done <<<"$abiertos"
}

o_estados() {
  sin_args "$@"
  con_tablero
  tarjetas | awk -F'\t' '$2 != "" { print $1 " " $2 }'
}

o_estado() {
  args 1 "$@"; numero "$1"
  con_tablero
  local e; e="$(kanban item get "$REPO" "$1" Status)"
  echo "${e:-Backlog}"
}

o_mover() {
  args 2 "$@"; numero "$1"
  con_tablero
  estado_valido "$2"
  mover "$1" "$2"
}

# --- El issue ------------------------------------------------------------------------
o_abierto() {
  args 1 "$@"; numero "$1"
  local s; s="$(github issue state "$1")" || falla "no se puede leer el estado del issue $1"
  [[ "$s" == OPEN ]] || exit 1
}

o_titulo() {
  args 1 "$@"; numero "$1"
  github issue title "$1"
}

o_leer() {
  args 1 "$@"; numero "$1"
  # util/github.sh no tiene el cuerpo: es lo único que se lee con gh directamente
  gh issue view "$1" --json title,body --jq '"# \(.title)\n\n\(.body | gsub("\r"; ""))"' \
    || falla "no se puede leer el issue $1"
}

# --- Los comentarios -----------------------------------------------------------------
o_comentarios() {
  args 1 "$@"; numero "$1"
  cargar_repo
  github comment ls "$1" --author "$DUENO" --prefix "$MARCA" \
    | jq -r "$JQ_SIN_MARCAS"' "==== \(.date) ====\n\(.body | sin_marcas | sub("\\s+$"; ""))\n"'
}

o_comentar() {
  args 1 "$@"; numero "$1"
  local texto; texto="$(leer_texto)"
  if (( SECO )); then seco "se publicaría en el issue $1 un comentario de la fábrica: $(head -1 <<<"$texto")"; return 0; fi
  github comment add "$1" <<<"$MARCA"$'\n'"$texto"
}

o_persona() {
  sin_args "$@"
  cargar_repo
  echo "$DUENO"
}

# --- Las rondas de Humano ------------------------------------------------------------
o_abrir_ronda() {
  args 4 "$@"; numero "$1"
  local n="$1" tipo="$2" sha="$3" titulo="$4" texto
  [[ "$tipo" =~ ^[a-z][a-z-]*$ ]] || uso "tipo de ronda no válido: $tipo"
  [[ "$sha" =~ ^[0-9a-f]{40}$ ]] || uso "el SHA tiene que ser completo: $sha"
  [[ -n "$titulo" && "$titulo" != *$'\n'* ]] || uso "el título tiene que ser una línea"
  texto="$(leer_texto)"
  con_tablero
  if (( SECO )); then
    seco "se abriría una ronda «$tipo» en el issue $n (### $titulo), en ${sha:0:7}"
  else
    github comment add "$n" <<<"$MARCA"$'\n'"<!-- factory:humano:$tipo:$n:$sha -->"$'\n'"### $titulo"$'\n'"@$DUENO, $texto"
  fi
  mover "$n" Humano
}

# La ronda vigente (el último comentario de la fábrica con marca de ronda) y lo
# respondido después, si vale como ronda del issue. Si no vale, el motivo por
# stdout y sale con 1. Lo que es de la fábrica (que el SHA sea HEAD de issue-N,
# que exista el skill del tipo) lo comprueba quien llama.
o_respuesta() {
  args 1 "$@"; numero "$1"
  cargar_repo
  local n="$1" comentarios ronda marca rn sha tipo id e posteriores c a
  comentarios="$(github comment ls "$n" | jq -c '.body |= gsub("\r"; "")')"
  ronda="$(jq -sc --arg d "$DUENO" --arg m "$MARCA"$'\n'"<!-- factory:humano:" \
    '[.[] | select(.author == $d and (.body | startswith($m)))] | last // empty' <<<"$comentarios")"
  [[ -n "$ronda" ]] || no_vale "no hay ningún comentario de Humano con marca de ronda"
  marca="$(jq -r '.body | split("\n")[1] | capture("^<!-- factory:humano:(?<t>[a-z][a-z-]*):(?<n>[0-9]+):(?<s>[0-9a-f]{40}) -->$") | "\(.t) \(.n) \(.s)"' <<<"$ronda" 2>/dev/null || true)"
  [[ -n "$marca" ]] || no_vale "la marca de ronda del último comentario de Humano está mal formada"
  read -r tipo rn sha <<<"$marca"
  [[ "$rn" == "$n" ]] || no_vale "la ronda es del issue $rn, no de este"
  id="$(jq -r .id <<<"$ronda")"
  while read -r e; do
    [[ -n "$e" ]] || continue
    tiene_permiso "$e" || no_vale "el comentario de la ronda lo ha editado $e, que no tiene permiso de escritura"
  done < <(github comment editors "$id")
  # Los posteriores que no son de la fábrica (ni lo parecen) y son de cuentas con permiso
  posteriores='[]'
  while IFS= read -r c; do
    [[ -n "$c" ]] || continue
    a="$(jq -r .author <<<"$c")"
    tiene_permiso "$a" || continue
    posteriores="$(jq -c --argjson c "$c" '. + [{fecha: $c.date, autor: $c.author, texto: $c.body}]' <<<"$posteriores")"
  done < <(jq -c --arg d "$(jq -r .date <<<"$ronda")" --arg m "$MARCA" \
             'select(.date > $d and (.body | startswith($m) | not))' <<<"$comentarios")
  jq -c --arg tipo "$tipo" --argjson issue "$n" --arg sha "$sha" --argjson p "$posteriores" "$JQ_SIN_MARCAS"'
    {tipo: $tipo, issue: $issue, sha: $sha, url: .url, fecha: .date, texto: (.body | sin_marcas), comentarios: $p}' \
    <<<"$ronda"
}

# El último comentario de la fábrica cuyo título («### ...», la primera línea sin
# marcas) empieza por TÍTULO, creado en FECHA o después.
o_ultimo() {
  local pos=() desde=0
  while (( $# )); do
    case "$1" in
      --desde) [[ -n "${2:-}" ]] || uso "--desde necesita una fecha"
               desde="$(date -d "$2" +%s 2>/dev/null)" || uso "fecha no válida: $2"; shift 2 ;;
      *) pos+=("$1"); shift ;;
    esac
  done
  args 2 "${pos[@]}"; numero "${pos[0]}"
  cargar_repo
  local c
  c="$(github comment ls "${pos[0]}" --author "$DUENO" --prefix "$MARCA" \
    | jq -sc --arg t "### ${pos[1]}" --argjson desde "$desde" "$JQ_SIN_MARCAS"'
        [.[] | select((.body | sin_marcas | startswith($t)) and ((.date | fromdateiso8601) >= $desde))]
        | last // empty | {id: .num, fecha: .date, texto: (.body | sin_marcas)}')"
  [[ -n "$c" ]] || exit 1
  echo "$c"
}

# Cambia el texto de un comentario de la fábrica (el «id» de ultimo).
o_editar() {
  args 1 "$@"
  [[ "$1" =~ ^[0-9]+$ ]] || uso "no es un id de comentario: $1"
  local texto; texto="$(leer_texto)"
  if (( SECO )); then seco "se cambiaría el texto del comentario $1: $(head -1 <<<"$texto")"; return 0; fi
  github comment edit "$1" <<<"$MARCA"$'\n'"$texto"
}

# --- Un agente trabajando ------------------------------------------------------------
o_trabajando() {
  local ver=0 pos=()
  while (( $# )); do case "$1" in --ver) ver=1; shift ;; *) pos+=("$1"); shift ;; esac; done
  args 1 "${pos[@]}"; numero "${pos[0]}"
  local n="${pos[0]}"
  if (( ver )); then en_lista "$n" "$(numeros_con "$TRABAJANDO" all)" || exit 1; return 0; fi
  if (( SECO )); then seco "el issue $n quedaría marcado con un agente trabajando"; return 0; fi
  github label add "$n" "$TRABAJANDO"
}

o_libre() {
  args 1 "$@"; numero "$1"
  if (( SECO )); then seco "el issue $1 quedaría sin un agente trabajando"; return 0; fi
  en_lista "$1" "$(numeros_con "$TRABAJANDO" all)" || return 0
  github label rm "$1" "$TRABAJANDO"
}

# Todos, también los cerrados. Escribe los que estaban marcados, uno por línea.
o_liberar_todos() {
  sin_args "$@"
  local n
  for n in $(numeros_con "$TRABAJANDO" all); do
    if (( SECO )); then seco "el issue $n quedaría sin un agente trabajando"
    else github label rm "$n" "$TRABAJANDO"; fi
    echo "$n"
  done
}

# --- Cerrar --------------------------------------------------------------------------
o_cerrar() {
  local descartar=0 pos=()
  while (( $# )); do case "$1" in --descartar) descartar=1; shift ;; *) pos+=("$1"); shift ;; esac; done
  args 1 "${pos[@]}"; numero "${pos[0]}"
  local n="${pos[0]}" texto; texto="$(leer_texto)"
  con_tablero
  if (( SECO )); then
    seco "se cerraría el issue $n como $( ((descartar)) && echo 'no planificado' || echo completado) (con un comentario de la fábrica: $(head -1 <<<"$texto")) y pasaría a Hecho"
    return 0
  fi
  if (( descartar )); then github issue close "$n" --not-planned "$MARCA"$'\n'"$texto"
  else github issue close "$n" "$MARCA"$'\n'"$texto"; fi
  kanban item set "$REPO" "$n" Status Hecho
}

# =====================================================================================
# Bajo nivel
# =====================================================================================

# --- El tablero y el issue status ----------------------------------------------------
con_tablero() {
  cargar_config
  cargar_repo
  [[ -n "$TABLERO" ]] || falla "agents.config.js no tiene factory.tablero: lanzar factory/tablero.sh"
}
kanban() { KANBAN_OWNER="$DUENO" KANBAN_NUMBER="$TABLERO" "$UTIL/kanban.sh" "$@"; }

# Una línea "N<TAB>ESTADO" por issue del tablero (ESTADO vacío si no tiene columna).
tarjetas() { kanban item ls "$REPO" Status | jq -r '"\(.number)\t\(.fields.Status)"'; }
# estado_en TARJETAS N: el estado del issue N ("" si no está o no tiene columna).
estado_en() { awk -F'\t' -v n="$2" '$1 == n { print $2; exit }' <<<"$1"; }

estado_valido() {
  lista_estados | grep -cxF -- "$1" >/dev/null || uso "estado desconocido: $1 (son: $(lista_estados | paste -sd, | sed 's/,/, /g'))"
}

# status_de ESTADO: el issue status que le toca a un issue abierto en ESTADO;
# "" si no se toca.
status_de() {
  case "$1" in
    Backlog)   echo Backlog ;;
    Pendiente) echo Todo ;;
    Humano)    echo "In review" ;;
    Hecho)     echo "" ;;                         # lo pone GitHub al cerrar
    *)         echo "In progress" ;;              # las fases y Respondido
  esac
}

# mover N ESTADO: la columna (añade el issue al tablero si no estaba) y el issue
# status. Si falla el tablero, falla; si falla el status, avisa y sigue.
mover() {
  local n="$1" e="$2" st
  st="$(status_de "$e")"
  if (( SECO )); then seco "el issue $n pasaría a $e (tablero: $e; issue status: ${st:-sin cambiar})"; return 0; fi
  kanban item set "$REPO" "$n" Status "$e"
  reflejar_status "$n" "$st"
}

# reflejar_status N STATUS: pone el issue status si hace falta. Nunca falla. No
# toca los issues cerrados: poner un status abierto los reabriría.
reflejar_status() {
  local n="$1" st="$2" actual
  [[ -n "$st" ]] || return 0
  if ! actual="$(github issue status "$n")"; then
    aviso "no se puede leer el issue status del issue $n; el tablero sí ha cambiado"; return 0
  fi
  case "$actual" in
    "$st") return 0 ;;
    Done|"Not planned"|Duplicate) aviso "el issue $n está cerrado ($actual): no se le cambia el issue status"; return 0 ;;
  esac
  github issue set-status "$n" "$st" \
    || aviso "no se ha podido poner el issue status $st al issue $n; el tablero sí ha cambiado"
}

# --- Etiquetas y permisos ------------------------------------------------------------
# numeros_con ETIQUETA open|all: los números de los issues con esa etiqueta.
numeros_con() { github issue ls --state "$2" --label "$1" | cut -d' ' -f1; }
# en_lista N LISTA: si N es una de las líneas de LISTA.
en_lista() { grep -cxF -- "$1" <<<"$2" >/dev/null; }

# Una vez por cuenta y ejecución.
tiene_permiso() {
  local a="$1"
  if [[ -z "${puede_escribir[$a]+x}" ]]; then
    if github user can-write "$a"; then puede_escribir[$a]=1; else puede_escribir[$a]=0; fi
  fi
  (( puede_escribir[$a] ))
}

# --- Argumentos y textos -------------------------------------------------------------
leer_argumentos() {
  SECO=0; FICHERO=""; ARGS=()
  ORDEN="${1:-}"; shift || true
  while (( $# )); do
    case "$1" in
      --dry-run) SECO=1; shift ;;
      --fichero) [[ -n "${2:-}" ]] || uso "--fichero necesita un fichero"
                 FICHERO="$2"; [[ "$FICHERO" == /* ]] || FICHERO="$PWD/$FICHERO"; shift 2 ;;
      *) ARGS+=("$1"); shift ;;
    esac
  done
  if [[ -n "$FICHERO" ]] && [[ ! "$ORDEN" =~ ^(comentar|abrir-ronda|editar|cerrar)$ ]]; then
    uso "$ORDEN no lee ningún texto: sobra --fichero"
  fi
  readonly ORDEN SECO FICHERO
}

# El texto de stdin o de --fichero, sin retornos de carro ni una marca de la
# fábrica al principio (las marcas las pone este script). Vacío no vale.
leer_texto() {
  local t
  if [[ -n "$FICHERO" ]]; then
    [[ -f "$FICHERO" ]] || uso "no existe el fichero $FICHERO"
    t="$(cat "$FICHERO")"
  else
    t="$(cat)"
  fi
  t="${t//$'\r'/}"
  [[ "$t" != "$MARCA"$'\n'* ]] || t="${t#"$MARCA"$'\n'}"
  [[ -n "${t//[[:space:]]/}" ]] || uso "el texto está vacío (se lee de stdin o de --fichero)"
  printf '%s' "$t"
}

args() { local n="$1"; shift; (( $# == n )) || uso "$ORDEN lleva $n argumentos"; }
sin_args() { (( $# == 0 )) || uso "$ORDEN no lleva argumentos"; }
numero() { [[ "${1:-}" =~ ^[0-9]+$ ]] || uso "no es un número de issue: ${1:-}"; }

# --- Salidas -------------------------------------------------------------------------
uso() { echo "$PROG: $*" >&2; echo "Lanzar '$PROG' para ver la ayuda." >&2; exit 2; }
# La de lib/comun.sh, pero con el código de error de este script.
falla() { echo "$PROG: $*" >&2; exit 3; }
aviso() { echo "$PROG: AVISO: $*" >&2; }
seco() { echo "dry-run: $*" >&2; }
# La respuesta no vale: el motivo por stdout y sale con 1.
no_vale() { echo "$*"; exit 1; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/lib/issue_manager.sh <orden> [argumentos] [--dry-run]

Todo lo del issue, en el idioma de la fábrica. Un ESTADO es Backlog, Pendiente,
una fase de factory.fases, Humano, Respondido o Hecho.

El repositorio
  preparar                    crea o actualiza la etiqueta que necesita la fábrica

El estado (en el host)
  sincronizar                 los issues abiertos sin estado pasan a Backlog, y los de
                              Backlog, Pendiente y Respondido reciben su issue status
  candidatos [--issue N | --autor LOGIN]
                              "N ESTADO" por issue que puede coger la fábrica (abierto,
                              fuera de Backlog, autor con permiso, sin bloqueos), del más
                              antiguo al más nuevo; por stderr, los que salta y por qué
                              (salvo los de Backlog). Con --issue o --autor, solo ese
                              issue o los de ese autor
  estados                     "N ESTADO" por issue que tiene estado
  estado N                    su estado (Backlog si no tiene)
  mover N ESTADO              le pone ese estado (y su issue status de GitHub)

El issue
  abierto N                   0 si está abierto, 1 si está cerrado
  titulo N                    su título
  leer N                      su título y su cuerpo

Los comentarios (los textos se leen de stdin, o de --fichero F)
  comentarios N               los de la fábrica, del más antiguo al más reciente, cada uno
                              tras una línea "==== <fecha> ===="
  comentar N                  publica el texto como comentario de la fábrica
  persona                     la cuenta de la persona, para mencionarla (@cuenta)
  abrir-ronda N TIPO SHA TÍTULO
                              publica una ronda de Humano ("### TÍTULO" y la mención a la
                              persona delante del texto; la responde do-factory-TIPO y vale
                              mientras HEAD de issue-N sea SHA) y pasa el issue a Humano
  respuesta N                 si la ronda vigente vale, un JSON con tipo, issue, sha, url,
                              fecha, texto y comentarios (los posteriores de cuentas con
                              permiso: fecha, autor, texto); si no, el motivo y sale con 1
  ultimo N TÍTULO [--desde FECHA]
                              el último de la fábrica cuyo título empieza por TÍTULO, como
                              JSON {id, fecha, texto}; sale con 1 si no hay
  editar ID                   cambia el texto del comentario de la fábrica ID (el id de ultimo)

Un agente trabajando
  trabajando N [--ver]        lo marca; con --ver, sale con 0 si está marcado y con 1 si no
  libre N                     lo desmarca (nada si no estaba marcado)
  liberar-todos               desmarca todos, también los cerrados, y escribe cuáles

Cerrar
  cerrar N [--descartar]      lo cierra con el texto como comentario de la fábrica, como
                              completado o (--descartar) como no planificado, y lo pasa a Hecho

--dry-run: las órdenes que escriben dicen por stderr lo que harían, sin tocar nada.
Salida: 0 bien (o «sí»), 1 «no» o «no vale», 2 uso incorrecto, 3 error.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
