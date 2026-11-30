#!/usr/bin/env bash
# El tablero Kanban de la fábrica: lo crea o lo completa, o comprueba que está
# bien. Es idempotente. No sabe nada de issues (ni mover, ni leer columnas, ni
# etiquetas): eso es de lib/issue_manager.sh. Lo lanza factory/tablero.sh.
# El uso, en ayuda() (al final) o con --help.
#
# El trabajo con GitHub lo hace factory/util/kanban.sh; aquí está lo propio de
# la fábrica: qué columnas hay y la vista Kanban.
#
# Lee agents.config.js: factory.fases y factory.tablero. Si no hay tablero,
# lo crea en la cuenta dueña del repositorio, lo enlaza al repositorio y
# escribe su número en factory.tablero.
#
# Columnas: el campo Status de serie del proyecto, con una opción por estado de
# la fábrica (lista_estados, en lib/comun.sh): Backlog, Pendiente, una por
# fase, Hecho, Humano y Respondido. Al cambiar las opciones se borran las de serie (Todo, In
# Progress, Done), y GitHub desactiva las automatizaciones que las usaban.
# Se usa Status y no un campo propio porque la API solo crea vistas de
# tablero agrupadas por Status.
# Las opciones que sobran se borran solo si ninguna tarjeta las usa.
#
# Códigos de salida: 0 bien, 1 falla (con comprobar: algo está mal), 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=comun.sh
source "$(dirname "$0")/comun.sh"

readonly VISTA="Kanban"

# Globales:
#   COMPROBAR    1 con comprobar (leer_argumentos)
#   fallos       lo que está mal, para decirlo todo al final
# Y las de lib/comun.sh. TABLERO cambia si se crea el tablero.

main() {
  leer_argumentos "$@"
  ir_a_principal
  cargar_config
  cargar_repo
  crear_o_comprobar
}

# =====================================================================================
# Las acciones
# =====================================================================================

# Crea lo que falte o, con comprobar, dice lo que falta. Los fallos se juntan
# y se dicen todos al final.
crear_o_comprobar() {
  fallos=()
  asegurar_tablero
  asegurar_enlace
  asegurar_columnas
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

# Las columnas que tiene que haber: una por estado de la fábrica, con su color.
# Las que ya existen conservan el suyo.
asegurar_columnas() {
  local actuales usadas esperadas estados f i
  mapfile -t actuales < <(kanban field options Status)
  mapfile -t estados < <(lista_estados)
  local colores_fase=(BLUE YELLOW ORANGE PURPLE PINK) nombres=() colores=() nf=0
  for f in "${estados[@]}"; do
    nombres+=("$f")
    case "$f" in
      Backlog)    colores+=(GRAY) ;;
      Pendiente)  colores+=(GRAY) ;;
      Hecho)      colores+=(GREEN) ;;
      Humano)     colores+=(RED) ;;
      Respondido) colores+=(PINK) ;;
      *)          colores+=("${colores_fase[$((nf % ${#colores_fase[@]}))]}"); nf=$((nf + 1)) ;;
    esac
  done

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

asegurar_vista() {
  kanban view exists "$VISTA" --layout board && return 0
  if (( COMPROBAR )); then apuntar_fallo "Falta la vista de tablero $VISTA"
  else kanban view create "$VISTA" --layout board; echo "Creada la vista de tablero $VISTA"; fi
}

# La vista de tabla "View 1" que trae todo proyecto se deja. No la llama nadie:
# está para quien quiera borrarla a mano.
borrar_vista_por_defecto() { kanban view rm "View 1"; }

# =====================================================================================
# Bajo nivel
# =====================================================================================
leer_argumentos() {
  case "${1:-}" in
    crear) COMPROBAR=0 ;;
    comprobar) COMPROBAR=1 ;;
    -h|--help|help) ayuda; exit 0 ;;
    *) uso ;;
  esac
  [[ $# -eq 1 ]] || uso
  readonly COMPROBAR
}
uso() { ayuda >&2; exit 2; }
kanban() { KANBAN_OWNER="$DUENO" KANBAN_NUMBER="$TABLERO" "$UTIL/kanban.sh" "$@"; }
apuntar_fallo() { fallos+=("$1"); }
# lista A B C → "A, B, C"
lista() { local IFS=,; local s="$*"; echo "${s//,/, }"; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/lib/kanban_manager.sh crear | comprobar

El tablero Kanban de la fábrica (factory.tablero en agents.config.js). Lo
lanza factory/tablero.sh.

  crear        crea o completa el tablero: enlace al repositorio, columnas y vista Kanban
  comprobar    no crea nada: sale con 0 si está todo bien y con 1 si no, diciendo qué falta
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
