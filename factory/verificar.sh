#!/usr/bin/env bash
# Red de seguridad: pasa todas las pruebas de factory.verificar sobre una rama
# del host, en un sandbox nuevo (un clon limpio), y lo destruye al acabar.
#
#   factory/verificar.sh <rama> <log>
#
# <rama> es una rama local del host (issue-N, o la de desarrollo con un squash
# sin subir): el sandbox la trae del repositorio del host, así que no hace falta
# que esté en GitHub ni activa. Escribe la salida de cada orden en <log>. Sale
# con 0 si pasan todas.
set -euo pipefail

T_ORDEN=3600   # límite de cada orden, dentro del sandbox

main() {
  leer_argumentos "$@"
  preparar
  crear_sandbox_limpio
  pasar_pruebas
}

preparar() {
  local raiz principal
  raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
  principal="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"
  cd "$principal"
  U="$principal/factory/util"
  local cfg; cfg="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))')"
  plantilla="$(jq -r '.factory.plantilla' <<<"$cfg")"
  mapfile -t verificar < <(jq -r '.factory.verificar[]?' <<<"$cfg")
  (( ${#verificar[@]} )) || { echo "agents.config.js no tiene factory.verificar" >&2; exit 2; }
  git show-ref -q --verify "refs/heads/$ref" || { echo "No existe la rama local $ref" >&2; exit 2; }
  sb="verificar-$(tr -c 'a-zA-Z0-9' '-' <<<"$ref" | sed 's/-*$//')"
  mkdir -p "$(dirname "$log")"; : > "$log"
}

# Un sandbox nuevo con la rama, como «verificar». Si ya había uno con ese nombre
# (de una verificación que se cortó), se tira.
crear_sandbox_limpio() {
  sandbox sandbox rm "$sb"
  sandbox sandbox create "$sb" "$plantilla" . 2>>"$log"
  trap 'sandbox sandbox rm "$sb" >/dev/null 2>&1 || true' EXIT
  sandbox repo checkout-branch "$sb" "$ref" verificar >> "$log" 2>&1
  echo "Rama $ref en $(sandbox sandbox exec "$sb" git log -1 --format='%h %s')" | tee -a "$log"
}

# Las órdenes de factory.verificar, en orden y desde la raíz. Para en la primera que falla.
pasar_pruebas() {
  local orden
  for orden in "${verificar[@]}"; do
    echo "\$ $orden" | tee -a "$log"
    if ! sandbox sandbox exec --timeout "$T_ORDEN" "$sb" bash -lc "$orden" >> "$log" 2>&1; then
      echo "   → FALLA" | tee -a "$log"; exit 1
    fi
    echo "   → bien" | tee -a "$log"
  done
  echo "Red de seguridad bien" | tee -a "$log"
}

# --- Bajo nivel ----------------------------------------------------------------------
leer_argumentos() {
  case "${1:-}" in -h|--help|help) ayuda; exit 0 ;; esac
  [[ $# -eq 2 && -n "$1" && -n "$2" ]] || { ayuda >&2; exit 2; }
  ref="$1"; log="$2"
}

sandbox() { "$U/sandbox.sh" "$@"; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/verificar.sh <rama> <log>

Red de seguridad: pasa todas las pruebas de factory.verificar sobre una rama
local del host, en un sandbox nuevo (un clon limpio), y lo destruye al acabar.
Escribe la salida de cada orden en <log>. Sale con 0 si pasan todas.
FIN
}

main "$@"; exit
