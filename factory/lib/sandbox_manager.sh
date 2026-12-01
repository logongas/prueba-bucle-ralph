#!/usr/bin/env bash
# Los sandboxes de la fábrica, y solo esos: los crea con su red (lo usan el
# bucle y verificar.sh) y los gestiona a mano (listar, parar, borrar, comprobar).
# El uso, en ayuda() (al final) o con --help.
#
# sbx no tiene etiquetas: un sandbox es de la fábrica si su nombre es de los que
# pone ella (issue-N, verificar-..., cierre-...) y se creó sobre la carpeta
# principal de este repositorio (sandboxes_fabrica, en lib/comun.sh). Los demás
# no se tocan nunca, aunque se nombren.
#
# El bucle ya hace él solo lo de las acciones a mano: al arrancar borra los que
# sobran y, en cada vuelta, reinicia el daemon de sbx si se ha actualizado y da
# la red al sandbox del issue (con crear). Las acciones a mano son para cuando el
# bucle está parado, o para no esperar a la vuelta siguiente.
#
# Códigos de salida: 0 bien, 1 error, 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit
# shellcheck source=comun.sh
source "$(dirname "$0")/comun.sh"

# Globales:
#   ACCION    crear, ls, stop, rm, red, daemon o comprobar (leer_argumentos)
#   NOMBRES   los sandboxes que se han pedido; vacío: todos los de la fábrica
#   FORZAR    1 con --force: borrar aunque el bucle esté en marcha
#   RED       los hosts de factory.red (cargar_red; un array, puede estar vacío)

main() {
  leer_argumentos "$@"
  ir_a_principal
  case "$ACCION" in
    crear) cargar_config; cargar_red; crear ;;
    ls) listar ;;
    stop) parar ;;
    rm) borrar ;;
    red) cargar_config; cargar_red; red ;;
    daemon) reiniciar_daemon ;;
    comprobar) cargar_config; cargar_red; comprobar ;;
  esac
}

# Crea el sandbox (si no existe) sobre la carpeta principal, con la plantilla, la
# identidad de git de la fábrica y la red de factory.red. Si ya existía, solo le
# da la red: así un cambio de factory.red llega a los que ya estaban, sin
# borrarlos. Todo o nada: uno nuevo que se queda a medias se tira. No escribe nada.
crear() {
  local s="${NOMBRES[0]}"
  [[ "$s" =~ ^(issue-[0-9]+|verificar-.+|cierre-.+)$ ]] || falla "$s no es un nombre de sandbox de la fábrica"
  if sandbox sandbox exists "$s"; then
    abrir_red "$s" || falla "no se puede abrir la red del sandbox $s (factory.red)"
    return 0
  fi
  if ! { sandbox sandbox create "$s" "$PLANTILLA" "$PRINCIPAL" \
         && sandbox repo identity "$s" factory factory@localhost \
         && abrir_red "$s"; }; then
    sandbox sandbox rm "$s" >/dev/null 2>&1 || true
    falla "no se puede crear el sandbox $s"
  fi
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

# Lleva factory.red a los sandboxes pedidos (o a todos) y dice qué tiene cada uno.
red() {
  local lista s hosts
  lista="$(elegidos)" || exit 1
  [[ -n "$lista" ]] || { echo "La fábrica no tiene ningún sandbox."; return 0; }
  for s in $lista; do
    abrir_red "$s" || falla "no se puede abrir la red de $s"
    hosts="$(sandbox network ls "$s" | paste -sd ' ')" || falla "no se puede leer la red de $s"
    printf '%-30s %s\n' "$s" "${hosts:-(solo lo que deja sbx)}"
  done
}

# Todo lo que necesitan los sandboxes de la fábrica, sin cambiar nada. Dice qué
# falla y cómo arreglarlo; sale con 1 si algo falla.
comprobar() {
  local fallos=0 j s r
  ok()  { echo "  ✓ $*"; }
  mal() { echo "  ✗ $1"; echo "      → $2"; fallos=$((fallos + 1)); }

  echo "Máquina"
  for s in sbx docker jq git; do
    if command -v "$s" >/dev/null; then ok "$s instalado"; else mal "falta $s" "instálalo (factory/README.md, «Puesta en marcha»)"; fi
  done
  command -v sbx >/dev/null || { echo; echo "Sin sbx no se puede comprobar más."; exit 1; }
  if [[ -r /dev/kvm && -w /dev/kvm ]]; then ok "KVM accesible"
  else mal "no se puede usar /dev/kvm" "sudo usermod -aG kvm \"\$USER\" y volver a entrar en la sesión"; fi

  echo "sbx"
  if r="$(sandbox daemon check 2>&1)"; then ok "el daemon funciona"
  else mal "el daemon necesita reiniciarse (o falla): $r" "factory/lib/sandbox_manager.sh daemon"; fi
  if j="$(sbx diagnose --json </dev/null 2>/dev/null)" && [[ "$(jq '.summary.fail' <<<"$j")" == 0 ]]; then
    ok "sbx diagnose sin fallos"
  else
    mal "sbx diagnose da fallos: $(jq -r '[.checks[]? | select(.status=="fail") | .name] | join(", ")' <<<"${j:-null}" 2>/dev/null)" "sbx diagnose"
  fi
  j="$(sbx secret ls --json </dev/null 2>/dev/null)" || j='{}'
  if jq -e '.secrets[]? | select(.name=="anthropic")' <<<"$j" >/dev/null; then ok "login de Claude guardado (anthropic)"
  else mal "no hay login de Claude para los sandboxes" "factory/README.md, «Puesta en marcha»: /login en un sandbox de usar y tirar"; fi
  if jq -e '.secrets[]? | select(.name=="github")' <<<"$j" >/dev/null; then ok "token de GitHub guardado (github)"
  else mal "no hay token de GitHub para los sandboxes" "sbx secret set github (un fine-grained token con Contents e Issues)"; fi

  echo "Fábrica"
  if sandbox template exists "$PLANTILLA"; then ok "plantilla $PLANTILLA cargada"
  else mal "la plantilla $PLANTILLA no está cargada en sbx" "factory/sandbox/construir.sh"; fi
  if (( ${#RED[@]} )); then ok "red de los sandboxes (factory.red): ${RED[*]}"
  else ok "red de los sandboxes: solo lo que deja sbx (factory.red vacío)"; fi
  for s in $(sandboxes_fabrica); do
    [[ -z "$(comm -23 <(printf '%s\n' "${RED[@]}" | sort -u) <(sandbox network ls "$s" | sort -u))" ]] \
      || mal "$s no tiene toda la red de factory.red" "factory/lib/sandbox_manager.sh red $s"
  done

  echo
  if (( fallos )); then echo "$fallos cosas que arreglar."; exit 1; fi
  echo "Todo correcto."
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

# Los hosts de factory.red: lo que el sandbox puede usar además de lo que deja sbx.
cargar_red() {
  mapfile -t RED < <(config_de '.factory.red[]?')
  readonly RED
}

# abrir_red NOMBRE: le permite los hosts de factory.red (los que ya tiene no se repiten).
abrir_red() {
  (( ${#RED[@]} )) || return 0
  sandbox network allow "$1" "${RED[@]}"
}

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
    crear|ls|stop|rm|red|daemon|comprobar) ;;
    -h|--help|help) ayuda; exit 0 ;;
    *) echo "factory/lib/sandbox_manager.sh: acción desconocida: $ACCION" >&2; ayuda >&2; exit 2 ;;
  esac
  NOMBRES=(); FORZAR=0
  while (( $# )); do
    case "$1" in
      --force) FORZAR=1 ;;
      -h|--help) ayuda; exit 0 ;;
      -*) echo "factory/lib/sandbox_manager.sh: opción desconocida: $1" >&2; exit 2 ;;
      *) NOMBRES+=("$1") ;;
    esac
    shift
  done
  [[ "$ACCION" == ls || "$ACCION" == daemon || "$ACCION" == comprobar ]] && (( ${#NOMBRES[@]} )) \
    && { echo "factory/lib/sandbox_manager.sh: $ACCION no lleva nombres" >&2; exit 2; }
  [[ "$ACCION" == crear ]] && (( ${#NOMBRES[@]} != 1 )) \
    && { echo "factory/lib/sandbox_manager.sh: crear lleva un nombre" >&2; exit 2; }
  readonly ACCION FORZAR
}

# =====================================================================================
# Mensajes de ayuda
# =====================================================================================
ayuda() {
  cat <<'EOF'
Uso: factory/lib/sandbox_manager.sh [ACCIÓN] [NOMBRE|N...]

Solo toca los sandboxes de la fábrica: issue-N, verificar-... y cierre-...
creados sobre la carpeta principal de este repositorio.

  crear NOMBRE           lo crea (si no existe) con la plantilla, la identidad de
                         git de la fábrica y la red de factory.red; si ya existía,
                         solo le da la red. Lo usan el bucle y verificar.sh
  ls                     (por defecto) los sandboxes de la fábrica y su estado
  stop [NOMBRE|N...]     los para (todos si no se dice cuáles); no se pierde nada
  rm [--force] [NOMBRE|N...]
                         los borra (todos si no se dice cuáles). Antes sube la
                         rama de cada issue-N. Sin --force, no lo hace si el
                         bucle está en marcha
  red [NOMBRE|N...]      les da la red de factory.red (a todos si no se dice a
                         cuáles) y muestra la que tiene cada uno. El bucle ya lo
                         hace solo; esto es para no esperar a la vuelta siguiente
  comprobar              comprueba, sin cambiar nada, lo que necesitan los
                         sandboxes: sbx, KVM, el daemon, los logins, la
                         plantilla y la red. Dice cómo arreglar lo que falle
  daemon                 reinicia el daemon de sbx si se ha actualizado (para
                         todos los sandboxes, también los que no son de la fábrica)

N es el número de un issue: 12 es issue-12.
EOF
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
