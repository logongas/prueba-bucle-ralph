#!/usr/bin/env bash
# El tablero Kanban de la fábrica: lo crea o lo completa, y mueve tarjetas.
# Es idempotente. El trabajo con GitHub lo hace factory/util/kanban.sh; aquí está lo
# propio de la fábrica: qué columnas hay, el campo Agent-ready y la vista Kanban.
# El uso, en ayuda() (al final) o con --help.
#
# Lee agents.config.js: factory.fases y factory.tablero. Si no hay tablero,
# lo crea en la cuenta dueña del repositorio, lo enlaza al repositorio y
# escribe su número en factory.tablero.
#
# Columnas: el campo Status de serie del proyecto, con las opciones
# Pendiente, una por fase, Hecho, Humano y Respondido. Las tarjetas las mueve
# la fábrica, salvo de Humano a Respondido, que lo hace la persona cuando ha
# respondido en el issue. Al cambiar las opciones se borran las de serie (Todo, In
# Progress, Done), y GitHub desactiva las automatizaciones que las usaban.
# Se usa Status y no un campo propio porque la API solo crea vistas de
# tablero agrupadas por Status.
# Las opciones que sobran se borran solo si ninguna tarjeta las usa.
#
# Códigos de salida: 0 bien, 1 falla (con --comprobar: algo está mal), 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

readonly VISTA="Kanban"

# Globales:
#   MODO, COMPROBAR, ISSUE, COLUMNA   los argumentos (leer_argumentos)
#   fallos                            lo que está mal, para decirlo todo al final
# Y las de lib/comun.sh. TABLERO cambia si se crea el tablero.

main() {
  leer_argumentos "$@"
  preparar
  case "$MODO" in
    columna) kanban item get "$REPO" "$ISSUE" Status ;;
    mover)   kanban item set "$REPO" "$ISSUE" Status "$COLUMNA"; echo "Issue $ISSUE en $COLUMNA" ;;
    anadir)  anadir "$ISSUE" ;;
    listar)  tarjetas ;;
    "")      crear_o_comprobar ;;
  esac
}

# =====================================================================================
# Las acciones
# =====================================================================================
preparar() {
  ir_a_principal
  cargar_config
  cargar_repo
  if [[ -n "$MODO" ]] && ! { [[ -n "$TABLERO" ]] && kanban board exists; }; then
    falla "no hay tablero: lanzar factory/tablero.sh"
  fi
}

anadir() {
  kanban item exists "$REPO" "$1" && return 0
  anadir_tarjeta "$1"
  echo "Issue $1 añadido al tablero (Pendiente, Agent-ready No)"
}

# Crea lo que falte o, con --comprobar, dice lo que falta. Los fallos se juntan
# y se dicen todos al final.
crear_o_comprobar() {
  fallos=()
  asegurar_tablero
  asegurar_enlace
  asegurar_columnas
  asegurar_agent_ready
  asegurar_vista
  local url; url="$(kanban board url)"
  if (( ${#fallos[@]} )); then
    printf 'Mal: %s\n' "${fallos[@]}" >&2
    echo "Lanzar factory/tablero.sh para arreglarlo." >&2
    exit 1
  fi
  if (( COMPROBAR )); then echo "Tablero bien: $url"; else echo "Tablero listo: $url"; fi
}

asegurar_tablero() {
  [[ -n "$TABLERO" ]] && kanban board exists && return 0
  if (( COMPROBAR )); then
    if [[ -n "$TABLERO" ]]; then apuntar_fallo "No existe el tablero $TABLERO de $DUENO"
    else apuntar_fallo "agents.config.js no tiene factory.tablero"; fi
    printf 'Mal: %s\n' "${fallos[@]}" >&2
    exit 1
  fi
  TABLERO="$(kanban board create "${REPO#*/}")"
  echo "Creado el tablero $TABLERO: ${REPO#*/}"
  escribir_numero_en_config
  echo "Escrito factory.tablero: $TABLERO en agents.config.js"
}

escribir_numero_en_config() {
  if grep -c '^\s*tablero:' agents.config.js >/dev/null; then
    sed -i -E "s/^(\s*)tablero:.*/\1tablero: $TABLERO,/" agents.config.js
  else
    sed -i -E "0,/^(\s*)plantilla:.*/s//&\n\1tablero: $TABLERO,/" agents.config.js
  fi
  [[ "$(config_json | jq -r .factory.tablero)" == "$TABLERO" ]] \
    || falla "no se pudo escribir factory.tablero en agents.config.js"
}

asegurar_enlace() {
  kanban board is-linked "$REPO" && return 0
  if (( COMPROBAR )); then apuntar_fallo "El tablero no está enlazado a $REPO"
  else kanban board link "$REPO"; echo "Enlazado a $REPO"; fi
}
# Las columnas que tiene que haber: Pendiente, una por fase, Hecho, Humano y
# Respondido, con su color. Las que ya existen conservan el suyo.
asegurar_columnas() {
  local actuales usadas esperadas fases f i
  mapfile -t actuales < <(kanban field options Status)
  mapfile -t fases < <(config_de '.factory.fases[]')
  local colores_fase=(BLUE YELLOW ORANGE PURPLE PINK) nombres=() colores=()
  nombres+=(Pendiente); colores+=(GRAY)
  for i in "${!fases[@]}"; do nombres+=("${fases[$i]}"); colores+=("${colores_fase[$((i % ${#colores_fase[@]}))]}"); done
  nombres+=(Hecho Humano Respondido); colores+=(GREEN RED PINK)

  # Lo que quedará: las deseadas y, detrás, las que sobran pero usa alguna tarjeta.
  usadas="$(kanban item ls "$REPO" Status | jq -r '.fields.Status | select(. != "")' | sort -u)"
  esperadas=("${nombres[@]}")
  for f in "${actuales[@]}"; do
    printf '%s\n' "${nombres[@]}" | grep -cxF -- "$f" >/dev/null && continue
    grep -cxF -- "$f" <<<"$usadas" >/dev/null && esperadas+=("$f")
  done
  [[ "$(printf '%s\n' "${esperadas[@]}")" == "$(printf '%s\n' "${actuales[@]}")" ]] && return 0

  if (( COMPROBAR )); then
    apuntar_fallo "Las columnas (Status) son $(lista "${actuales[@]}") y deberían ser $(lista "${esperadas[@]}")"
    return 0
  fi
  local opciones=()
  for i in "${!nombres[@]}"; do
    if printf '%s\n' "${actuales[@]}" | grep -cxF -- "${nombres[$i]}" >/dev/null; then opciones+=("${nombres[$i]}")
    else opciones+=("${nombres[$i]}:${colores[$i]}"); fi
  done
  kanban field set-options Status "${opciones[@]}"
  echo "Columnas: $(lista "${esperadas[@]}")"
}

asegurar_agent_ready() {
  if ! kanban field exists Agent-ready; then
    if (( COMPROBAR )); then apuntar_fallo "Falta el campo Agent-ready"
    else kanban field create Agent-ready Yes No; echo "Creado el campo Agent-ready (Yes, No)"; fi
    return 0
  fi
  local opciones o; opciones="$(kanban field options Agent-ready)"
  for o in Yes No; do
    grep -cxF "$o" <<<"$opciones" >/dev/null || apuntar_fallo "Al campo Agent-ready le falta la opción $o (añadirla en la web)"
  done
}

asegurar_vista() {
  kanban view exists "$VISTA" --layout board && return 0
  if (( COMPROBAR )); then apuntar_fallo "Falta la vista de tablero $VISTA"
  else kanban view create "$VISTA" --layout board; echo "Creada la vista de tablero $VISTA"; fi
}

# La vista de tabla "View 1" que trae todo proyecto se deja. Para borrarla:
#   KANBAN_OWNER=<dueño> KANBAN_NUMBER=<n> factory/util/kanban.sh view rm "View 1"

# =====================================================================================
# Bajo nivel
# =====================================================================================
leer_argumentos() {
  COMPROBAR=0; MODO=""; ISSUE=""; COLUMNA=""
  case "${1:-}" in
    --comprobar) COMPROBAR=1 ;;
    --columna) [[ $# -eq 2 ]] || uso; MODO=columna; ISSUE="$2" ;;
    --mover) [[ $# -eq 3 ]] || uso; MODO=mover; ISSUE="$2"; COLUMNA="$3" ;;
    --anadir) [[ $# -eq 2 ]] || uso; MODO=anadir; ISSUE="$2" ;;
    --listar) [[ $# -eq 1 ]] || uso; MODO=listar ;;
    -h|--help|help) ayuda; exit 0 ;;
    "") ;;
    *) uso ;;
  esac
  readonly COMPROBAR MODO ISSUE COLUMNA
}
uso() { ayuda >&2; exit 2; }
apuntar_fallo() { fallos+=("$1"); }
# lista A B C → "A, B, C"
lista() { local IFS=,; local s="$*"; echo "${s//,/, }"; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/tablero.sh [--comprobar | --columna N | --mover N COLUMNA | --anadir N | --listar]

El tablero Kanban de la fábrica (factory.tablero en agents.config.js).

  (sin opciones)       crea o completa el tablero: columnas, Agent-ready y la vista Kanban
  --comprobar          no crea nada: sale con 0 si está todo bien
  --columna N          escribe la columna del issue N ("" si no está en el tablero)
  --mover N COLUMNA    pone el issue N en esa columna (lo añade si no está)
  --anadir N           si el issue N no está, lo añade en Pendiente y con Agent-ready a No
  --listar             una línea JSON por issue: {"numero":N,"columna":"...","agent_ready":"..."}
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
