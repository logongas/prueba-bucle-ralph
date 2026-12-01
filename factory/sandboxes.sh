#!/usr/bin/env bash
# Gestiona a mano los sandboxes de la fábrica, y solo esos.
# El uso, en ayuda() (al final) o con --help.
#
# sbx no tiene etiquetas: un sandbox es de la fábrica si su nombre es de los que
# pone ella (issue-N, verificar-..., cierre-...) y se creó sobre la carpeta
# principal de este repositorio (sandboxes_fabrica, en lib/comun.sh). Los demás
# no se tocan nunca, aunque se nombren.
#
# El bucle ya hace lo mismo él solo: al arrancar borra los que sobran y, en cada
# vuelta, reinicia el daemon de sbx si se ha actualizado. Esto es para cuando el
# bucle está parado.
#
# Códigos de salida: 0 bien, 1 error, 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit
source "$(dirname "$0")/lib/comun.sh"

# Globales:
#   ACCION    ls, stop, rm o daemon (leer_argumentos)
#   NOMBRES   los sandboxes que se han pedido; vacío: todos los de la fábrica
#   FORZAR    1 con --force: borrar aunque el bucle esté en marcha

main() {
  leer_argumentos "$@"
  ir_a_principal
  case "$ACCION" in
    ls) listar ;;
    stop) parar ;;
    rm) borrar ;;
    daemon) reiniciar_daemon ;;
  esac
}

# Nombre y estado de cada sandbox de la fábrica.
listar() {
  local todos json s
  todos="$(sandboxes_fabrica)" || falla "no se pueden listar los sandboxes de la fábrica"
  [[ -n "$todos" ]] || { echo "La fábrica no tiene ningún sandbox."; return 0; }
  json="$(sbx ls --json </dev/null)" || falla "sbx ls falla"
  for s in $todos; do
    printf '%-30s %s\n' "$s" "$(jq -r --arg n "$s" '.[] | select(.name == $n) | .status // "?"' <<<"$json")"
  done
}

parar() {
  local lista s
  lista="$(elegidos)" || exit 1
  for s in $lista; do sandbox sandbox stop "$s"; echo "parado    $s"; done
}

# Antes de borrar un issue-N se sube su rama, por si tenía commits sin subir.
borrar() {
  local lista s
  if (( ! FORZAR )) && bucle_en_marcha; then
    falla "el bucle está en marcha: páralo antes, o usa --force"
  fi
  lista="$(elegidos)" || exit 1
  for s in $lista; do
    if [[ "$s" == issue-* ]]; then
      sandbox repo push "$s" "$s" >/dev/null 2>&1 || echo "AVISO: no se ha podido subir la rama $s" >&2
    fi
    sandbox sandbox rm "$s"; echo "borrado   $s"
  done
}

reiniciar_daemon() {
  local r
  r="$(sandbox daemon ensure)" || falla "el daemon de sbx no funciona"
  if [[ "$r" == restarted ]]; then echo "Reiniciado el daemon de sbx (se han parado todos los sandboxes)."
  else echo "El daemon de sbx está al día: no hace falta reiniciarlo."; fi
}

# =====================================================================================
# Bajo nivel
# =====================================================================================

# Los sandboxes pedidos (o todos los de la fábrica). Falla si alguno no es suyo.
elegidos() {
  local todos n
  todos="$(sandboxes_fabrica)" || falla "no se pueden listar los sandboxes de la fábrica"
  (( ${#NOMBRES[@]} )) || { echo "$todos"; return 0; }
  for n in "${NOMBRES[@]}"; do
    [[ "$n" =~ ^[0-9]+$ ]] && n="issue-$n"
    grep -qx -- "$n" <<<"$todos" || falla "$n no es un sandbox de la fábrica"
    echo "$n"
  done
}

bucle_en_marcha() { pgrep -f 'factory/factory\.sh' >/dev/null; }

leer_argumentos() {
  ACCION="${1:-ls}"; shift || true
  case "$ACCION" in
    ls|stop|rm|daemon) ;;
    -h|--help|help) ayuda; exit 0 ;;
    *) echo "factory/sandboxes.sh: acción desconocida: $ACCION" >&2; ayuda >&2; exit 2 ;;
  esac
  NOMBRES=(); FORZAR=0
  while (( $# )); do
    case "$1" in
      --force) FORZAR=1 ;;
      -h|--help) ayuda; exit 0 ;;
      -*) echo "factory/sandboxes.sh: opción desconocida: $1" >&2; exit 2 ;;
      *) NOMBRES+=("$1") ;;
    esac
    shift
  done
  [[ "$ACCION" == ls || "$ACCION" == daemon ]] && (( ${#NOMBRES[@]} )) \
    && { echo "factory/sandboxes.sh: $ACCION no lleva nombres" >&2; exit 2; }
  readonly ACCION FORZAR
}

# =====================================================================================
# Mensajes de ayuda
# =====================================================================================
ayuda() {
  cat <<'EOF'
Uso: factory/sandboxes.sh [ACCIÓN] [NOMBRE|N...]

Solo toca los sandboxes de la fábrica: issue-N, verificar-... y cierre-...
creados sobre la carpeta principal de este repositorio.

  ls                     (por defecto) los sandboxes de la fábrica y su estado
  stop [NOMBRE|N...]     los para (todos si no se dice cuáles); no se pierde nada
  rm [--force] [NOMBRE|N...]
                         los borra (todos si no se dice cuáles). Antes sube la
                         rama de cada issue-N. Sin --force, no lo hace si el
                         bucle está en marcha
  daemon                 reinicia el daemon de sbx si se ha actualizado (para
                         todos los sandboxes, también los que no son de la fábrica)

N es el número de un issue: 12 es issue-12.
EOF
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
