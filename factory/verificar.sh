#!/usr/bin/env bash
# Red de seguridad: pasa todas las pruebas de factory.verificar sobre una rama
# del host, en un sandbox nuevo (un clon limpio), y lo destruye al acabar.
# El uso, en ayuda() (al final) o con --help.
#
# La rama es una rama local del host (issue-N, o la de desarrollo con un squash
# sin subir): el sandbox la trae del repositorio del host, así que no hace falta
# que esté en GitHub ni activa.
#
# Códigos de salida: 0 pasan todas, 1 falla alguna (o no se puede preparar),
# 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

readonly T_ORDEN=3600   # límite de cada orden, dentro del sandbox

# Globales (las dejan leer_argumentos y preparar; no cambian después):
#   REF, LOG     los argumentos: la rama y el fichero de salida
#   VERIFICAR    las órdenes de factory.verificar
#   SB           el nombre del sandbox

main() {
  leer_argumentos "$@"
  preparar
  crear_sandbox_limpio
  pasar_pruebas
}

# =====================================================================================
# Los pasos
# =====================================================================================
preparar() {
  ir_a_principal
  cargar_config
  mapfile -t VERIFICAR < <(config_de '.factory.verificar[]?')
  (( ${#VERIFICAR[@]} )) || falla "agents.config.js no tiene factory.verificar"
  existe_ref "refs/heads/$REF" || falla "no existe la rama local $REF"
  SB="verificar-$(tr -c 'a-zA-Z0-9' '-' <<<"$REF" | sed 's/-*$//')"
  readonly VERIFICAR SB
  mkdir -p "$(dirname "$LOG")"; : > "$LOG"
}

# Un sandbox nuevo con la rama, como «verificar». Si ya había uno con ese nombre
# (de una verificación que se cortó), se tira.
crear_sandbox_limpio() {
  sandbox sandbox rm "$SB"
  sandbox sandbox create "$SB" "$PLANTILLA" . 2>>"$LOG"
  trap 'sandbox sandbox rm "$SB" >/dev/null 2>&1 || true' EXIT
  sandbox repo checkout-branch "$SB" "$REF" verificar >> "$LOG" 2>&1
  echo "Rama $REF en $(sandbox sandbox exec "$SB" git log -1 --format='%h %s')" | tee -a "$LOG"
}

# Las órdenes de factory.verificar, en orden y desde la raíz. Para en la primera que falla.
pasar_pruebas() {
  local orden
  for orden in "${VERIFICAR[@]}"; do
    echo "\$ $orden" | tee -a "$LOG"
    if ! sandbox sandbox exec --timeout "$T_ORDEN" "$SB" bash -lc "$orden" >> "$LOG" 2>&1; then
      echo "   → FALLA" | tee -a "$LOG"; exit 1
    fi
    echo "   → bien" | tee -a "$LOG"
  done
  echo "Red de seguridad bien" | tee -a "$LOG"
}

# =====================================================================================
# Bajo nivel
# =====================================================================================
leer_argumentos() {
  case "${1:-}" in -h|--help|help) ayuda; exit 0 ;; esac
  [[ $# -eq 2 && -n "$1" && -n "$2" ]] || { ayuda >&2; exit 2; }
  REF="$1"; LOG="$2"
  readonly REF LOG
}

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

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
