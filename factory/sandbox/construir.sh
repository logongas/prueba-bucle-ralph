#!/usr/bin/env bash
# Construye la plantilla del sandbox (el Dockerfile de esta carpeta) y la carga
# en sbx. El nombre sale de factory.plantilla en agents.config.js.
# El uso, en ayuda() (al final) o con --help.
#
# Códigos de salida: 0 bien, 1 falla, 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=../lib/comun.sh
source "$(dirname "$0")/../lib/comun.sh"

main() {
  case "${1:-}" in
    "") ;;
    -h|--help|help) ayuda; exit 0 ;;
    *) ayuda >&2; exit 2 ;;
  esac
  ir_a_principal
  cargar_config
  sandbox template build factory/sandbox "$PLANTILLA"
  echo "Plantilla cargada: $PLANTILLA"
}

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/sandbox/construir.sh

Construye la plantilla del sandbox con factory/sandbox/Dockerfile y la carga en
sbx con el nombre de factory.plantilla. Hay que repetirlo cada vez que cambie
el Dockerfile.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
