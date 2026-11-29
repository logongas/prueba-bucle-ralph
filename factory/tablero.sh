#!/usr/bin/env bash
# El tablero Kanban de la fábrica: lo crea o lo completa, y mueve tarjetas.
# Es idempotente. El trabajo con GitHub lo hace factory/util/kanban.sh; aquí está lo
# propio de la fábrica: qué columnas hay, el campo Agent-ready y la vista Kanban.
#
#   factory/tablero.sh                    crea lo que falte
#   factory/tablero.sh --comprobar        no crea nada: sale con 0 si está todo bien
#   factory/tablero.sh --columna N        escribe la columna del issue N ("" si no está)
#   factory/tablero.sh --mover N COLUMNA  pone el issue N en esa columna (lo añade
#                                         al tablero si no está)
#   factory/tablero.sh --anadir N         si el issue N no está en el tablero, lo añade
#                                         en Pendiente y con Agent-ready a No
#   factory/tablero.sh --listar           una línea JSON por issue del tablero:
#                                         {"numero":N,"columna":"...","agent_ready":"..."}
#
# Lee agents.config.js: factory.fases y factory.tablero. Si no hay tablero,
# lo crea en la cuenta dueña del repositorio, lo enlaza al repositorio y
# escribe su número en factory.tablero.
#
# Columnas: el campo Status de serie del proyecto, con las opciones
# Pendiente, una por fase, Hecho y Humano. Las tarjetas las mueve siempre
# la fábrica. Al cambiar las opciones se borran las de serie (Todo, In
# Progress, Done), y GitHub desactiva las automatizaciones que las usaban.
# Se usa Status y no un campo propio porque la API solo crea vistas de
# tablero agrupadas por Status.
# Las opciones que sobran se borran solo si ninguna tarjeta las usa.
set -euo pipefail

main() {
  leer_argumentos "$@"
  preparar
  case "$modo" in
    columna) kanban item get "$REPO" "$issue" Status ;;
    mover)   kanban item set "$REPO" "$issue" Status "$columna"; echo "Issue $issue en $columna" ;;
    anadir)  anadir "$issue" ;;
    listar)  listar ;;
    "")      crear_o_comprobar ;;
  esac
}

# --- Las acciones -------------------------------------------------------------
listar() {
  kanban item ls "$REPO" Status Agent-ready \
    | jq -c '{numero: .number, columna: .fields.Status, agent_ready: .fields["Agent-ready"]}'
}

anadir() {
  kanban item exists "$REPO" "$1" && return 0
  kanban item add "$REPO" "$1" >/dev/null
  kanban item set "$REPO" "$1" Status Pendiente
  kanban item set "$REPO" "$1" Agent-ready No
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
  (( comprobar )) && echo "Tablero bien: $url" || echo "Tablero listo: $url"
}

asegurar_tablero() {
  [[ -n "$numero" ]] && kanban board exists && return 0
  if (( comprobar )); then
    if [[ -n "$numero" ]]; then falla "No existe el tablero $numero de $dueno"; else falla "agents.config.js no tiene factory.tablero"; fi
    printf 'Mal: %s\n' "${fallos[@]}" >&2
    exit 1
  fi
  numero="$(KANBAN_OWNER="$dueno" "$U/kanban.sh" board create "$repo")"
  echo "Creado el tablero $numero: $repo"
  escribir_numero_en_config
  echo "Escrito factory.tablero: $numero en agents.config.js"
}

escribir_numero_en_config() {
  if grep -c '^\s*tablero:' agents.config.js >/dev/null; then
    sed -i -E "s/^(\s*)tablero:.*/\1tablero: $numero,/" agents.config.js
  else
    sed -i -E "0,/^(\s*)plantilla:.*/s//&\n\1tablero: $numero,/" agents.config.js
  fi
  [[ "$(config | jq -r .factory.tablero)" == "$numero" ]] \
    || { echo "No se pudo escribir factory.tablero en agents.config.js" >&2; exit 1; }
}

asegurar_enlace() {
  kanban board is-linked "$REPO" && return 0
  if (( comprobar )); then falla "El tablero no está enlazado a $REPO"
  else kanban board link "$REPO"; echo "Enlazado a $REPO"; fi
}

# Las columnas que tiene que haber: Pendiente, una por fase, Hecho y Humano, con
# su color. Las que ya existen conservan el suyo.
asegurar_columnas() {
  local actuales usadas esperadas fases f i
  mapfile -t actuales < <(kanban field options Status)
  mapfile -t fases < <(jq -r '.factory.fases[].nombre' <<<"$cfg")
  local colores_fase=(BLUE YELLOW ORANGE PURPLE PINK) nombres=() colores=()
  nombres+=(Pendiente); colores+=(GRAY)
  for i in "${!fases[@]}"; do nombres+=("${fases[$i]}"); colores+=("${colores_fase[$((i % ${#colores_fase[@]}))]}"); done
  nombres+=(Hecho Humano); colores+=(GREEN RED)

  # Lo que quedará: las deseadas y, detrás, las que sobran pero usa alguna tarjeta.
  usadas="$(kanban item ls "$REPO" Status | jq -r '.fields.Status | select(. != "")' | sort -u)"
  esperadas=("${nombres[@]}")
  for f in "${actuales[@]}"; do
    printf '%s\n' "${nombres[@]}" | grep -cxF -- "$f" >/dev/null && continue
    grep -cxF -- "$f" <<<"$usadas" >/dev/null && esperadas+=("$f")
  done
  [[ "$(printf '%s\n' "${esperadas[@]}")" == "$(printf '%s\n' "${actuales[@]}")" ]] && return 0

  if (( comprobar )); then
    falla "Las columnas (Status) son $(IFS=,; echo "${actuales[*]}" | sed 's/,/, /g') y deberían ser $(IFS=,; echo "${esperadas[*]}" | sed 's/,/, /g')"
    return 0
  fi
  local opciones=()
  for i in "${!nombres[@]}"; do
    if printf '%s\n' "${actuales[@]}" | grep -cxF -- "${nombres[$i]}" >/dev/null; then opciones+=("${nombres[$i]}")
    else opciones+=("${nombres[$i]}:${colores[$i]}"); fi
  done
  kanban field set-options Status "${opciones[@]}"
  echo "Columnas: $(IFS=,; echo "${esperadas[*]}" | sed 's/,/, /g')"
}

asegurar_agent_ready() {
  if ! kanban field exists Agent-ready; then
    if (( comprobar )); then falla "Falta el campo Agent-ready"
    else kanban field create Agent-ready Yes No; echo "Creado el campo Agent-ready (Yes, No)"; fi
    return 0
  fi
  local opciones o; opciones="$(kanban field options Agent-ready)"
  for o in Yes No; do
    grep -cxF "$o" <<<"$opciones" >/dev/null || falla "Al campo Agent-ready le falta la opción $o (añadirla en la web)"
  done
}

asegurar_vista() {
  kanban view exists "$VISTA" --layout board && return 0
  if (( comprobar )); then falla "Falta la vista de tablero $VISTA"
  else kanban view create "$VISTA" --layout board; echo "Creada la vista de tablero $VISTA"; fi
}

# La vista de tabla "View 1" que trae todo proyecto se deja. Para borrarla:
#   KANBAN_OWNER=<dueño> KANBAN_NUMBER=<n> factory/util/kanban.sh view rm "View 1"

# --- Bajo nivel ---------------------------------------------------------------
leer_argumentos() {
  comprobar=0; modo=""; issue=""; columna=""
  case "${1:-}" in
    --comprobar) comprobar=1 ;;
    --columna) [[ $# -eq 2 ]] || uso; modo=columna; issue="$2" ;;
    --mover) [[ $# -eq 3 ]] || uso; modo=mover; issue="$2"; columna="$3" ;;
    --anadir) [[ $# -eq 2 ]] || uso; modo=anadir; issue="$2" ;;
    --listar) [[ $# -eq 1 ]] || uso; modo=listar ;;
    -h|--help|help) ayuda; exit 0 ;;
    "") ;;
    *) uso ;;
  esac
}
uso() { ayuda >&2; exit 2; }

preparar() {
  local raiz; raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
  cd "$raiz"
  U="$raiz/factory/util"
  VISTA="Kanban"
  cfg="$(config)"
  dueno="$("$U/github.sh" repo owner)"
  repo="$("$U/github.sh" repo name)"
  REPO="$dueno/$repo"
  numero="$(jq -r '.factory.tablero // empty' <<<"$cfg")"
  if [[ -n "$modo" ]] && ! { [[ -n "$numero" ]] && kanban board exists; }; then
    echo "No hay tablero: lanzar factory/tablero.sh" >&2; exit 1
  fi
}

config() { node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))'; }
kanban() { KANBAN_OWNER="$dueno" KANBAN_NUMBER="$numero" "$U/kanban.sh" "$@"; }
falla() { fallos+=("$1"); }

# ==============================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# ==============================================================================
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

main "$@"; exit
