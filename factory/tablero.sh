#!/usr/bin/env bash
# Prepara lo que necesita la fábrica en GitHub, o comprueba que está bien. Es
# una fachada para la persona y para el arranque del bucle: el tablero lo hace
# lib/kanban_manager.sh, y lo que el repositorio necesita para los issues (las
# etiquetas), lib/issue_manager.sh. Es idempotente.
# El uso, en ayuda() (al final) o con --help.
#
# Códigos de salida: 0 bien, 1 falla (con --comprobar: algo está mal), 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

LIB="$(dirname "$0")/lib"
readonly LIB

main() {
  case "${1:-}" in
    "")          "$LIB/kanban_manager.sh" crear; "$LIB/issue_manager.sh" preparar ;;
    --comprobar) [[ $# -eq 1 ]] || uso; "$LIB/kanban_manager.sh" comprobar ;;
    -h|--help|help) ayuda ;;
    *) uso ;;
  esac
}

uso() { ayuda >&2; exit 2; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/tablero.sh [--comprobar]

Lo que necesita la fábrica en GitHub: el tablero Kanban (factory.tablero en
agents.config.js) y las etiquetas del repositorio.

  (sin opciones)   crea o completa el tablero (columnas y vista Kanban) y las
                   etiquetas agent-ready y agente trabajando
  --comprobar      no crea nada: sale con 0 si el tablero está bien

Mover issues o leer su estado: factory/lib/issue_manager.sh.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
