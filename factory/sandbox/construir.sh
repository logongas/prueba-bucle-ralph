#!/usr/bin/env bash
# Construye la plantilla del sandbox (el Dockerfile de esta carpeta) y la carga
# en sbx. El nombre sale de factory.plantilla en agents.config.js.
set -euo pipefail

main() {
  case "${1:-}" in
    "") ;;
    -h|--help|help) ayuda; exit 0 ;;
    *) ayuda >&2; exit 2 ;;
  esac
  local raiz plantilla
  raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
  cd "$raiz"
  plantilla="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(c.factory.plantilla)')"
  factory/util/sandbox.sh template build factory/sandbox "$plantilla"
  echo "Plantilla cargada: $plantilla"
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

main "$@"; exit
