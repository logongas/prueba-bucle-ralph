#!/usr/bin/env bash
# Cierra un issue de la fábrica: lo fusiona en la rama de desarrollo y lo cierra.
# Lo lanza /do-factory-cerrar después de que la persona haya revisado el issue.
# El uso, en ayuda() (al final) o con --help.
#
# En este orden, parando en el primer fallo:
#   1. issue-N al día con GitHub, y la rama de desarrollo traída a issue-N con
#      git merge, en su worktree. Si hay conflicto, para: se resuelve con
#      /do-factory-conflictos N.
#   2. git merge --squash issue-N en la rama de desarrollo local y commit
#      "feat(#N): <título>". Como issue-N ya trae la rama de desarrollo, no
#      puede haber conflicto.
#   3. Red de seguridad, ANTES del push: factory/verificar.sh sobre la rama de
#      desarrollo local, en un sandbox nuevo.
#   4. Push. Si lo rechazan porque alguien ha subido algo entre medias, se
#      deshace el squash y se vuelve al paso 1 (tres intentos).
#   5. Comprobar la fusión: origin/<rama> e issue-N no se diferencian.
#   6. Solo entonces: cerrar el issue, tarjeta a Hecho, borrar el worktree y la
#      rama issue-N (local y remota) y el sandbox issue-N.
# Si falla algo antes del 6, el issue y su rama se quedan como están, y la
# rama de desarrollo, como en el remoto.
#
# Con --descartar no se fusiona nada: se cierra el issue como «not planned» y
# se limpia como en el 6, pero la rama remota issue-N se conserva.
#
# Códigos de salida: 0 bien, 1 falla, 2 uso incorrecto, 3 conflicto al traer
# la rama de desarrollo (paso 1), 4 la red de seguridad falla (paso 3, o --verificar).
# Los distingue /do-factory-cerrar --respuestas, sin leer el texto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

readonly INTENTOS=3

# Globales (las deja leer_argumentos y preparar; no cambian después):
#   N, MODO             los argumentos (MODO: cerrar, verificar o descartar)
#   WT                  el worktree de issue-N
#   LOGS                la carpeta de logs del issue
#   MENSAJE             el mensaje del squash: "feat(#N): <título>"
# Las deja comprobar_fusion: SHA, el commit fusionado.

main() {
  leer_argumentos "$@"
  preparar
  if [[ "$MODO" == descartar ]]; then descartar; exit 0; fi
  local intento
  for intento in $(seq 1 "$INTENTOS"); do
    paso "1. issue-$N al día y con $RAMA (intento $intento)"
    issue_al_dia_con_desarrollo
    if [[ "$MODO" == verificar ]]; then solo_red_de_seguridad; exit 0; fi

    paso "2. git merge --squash issue-$N en $RAMA: $MENSAJE"
    squash

    paso "3. Red de seguridad sobre $RAMA con el squash, antes del push"
    factory/verificar.sh "$RAMA" "$LOGS/verificar.log" \
      || { deshacer; parar "$E_VERIFICAR" "la red de seguridad falla (salida en $LOGS/verificar.log). No se ha subido nada"; }

    paso "4. Push de $RAMA"
    subir_desarrollo && break
    deshacer
    (( intento < INTENTOS )) || falla "tres intentos sin poder subir $RAMA"
  done

  paso "5. Comprobar la fusión"
  comprobar_fusion

  paso "6. Cerrar el issue y limpiar"
  cerrar_y_limpiar
  echo "Issue $N cerrado: $SHA $MENSAJE"
}

# =====================================================================================
# Los pasos
# =====================================================================================
preparar() {
  ir_a_principal
  cargar_config
  exigir_principal_limpia
  [[ "$(github issue state "$N")" == "OPEN" ]] || falla "el issue $N no está abierto"
  MENSAJE="feat(#$N): $(github issue title "$N")"
  WT="$(ruta_worktree "$N")"
  LOGS=".factory/issue-$N"; mkdir -p "$LOGS"
  readonly MENSAJE WT LOGS
}

# Paso 1: issue-N al día con GitHub y con la rama de desarrollo, en su worktree.
issue_al_dia_con_desarrollo() {
  git fetch -q --prune origin
  existe_ref "refs/remotes/origin/issue-$N" || falla "no existe origin/issue-$N"
  existe_ref "refs/heads/issue-$N" || git branch -q "issue-$N" "origin/issue-$N"
  [[ -d "$WT" ]] || git worktree add -q "$WT" "issue-$N"
  [[ -z "$(git -C "$WT" status --porcelain)" ]] || falla "el worktree $WT tiene cambios sin commit"
  git -C "$WT" merge -q --ff-only "origin/issue-$N" 2>/dev/null \
    || git merge-base --is-ancestor "origin/issue-$N" "issue-$N" \
    || falla "issue-$N y origin/issue-$N se han separado: resolverlo a mano en $WT"
  if ! git -C "$WT" merge -q --no-edit "origin/$RAMA" >/dev/null 2>&1; then
    git -C "$WT" merge --abort
    parar "$E_CONFLICTO" "conflicto al traer $RAMA a issue-$N. Resolverlo con /do-factory-conflictos $N y volver a lanzar"
  fi
  empujar "$WT" "issue-$N"
}

# --verificar: la red de seguridad sobre issue-N, sin fusionar nada.
solo_red_de_seguridad() {
  paso "Red de seguridad sobre issue-$N"
  factory/verificar.sh "issue-$N" "$LOGS/verificar.log" || parar "$E_VERIFICAR" "la red de seguridad falla (salida en $LOGS/verificar.log)"
  echo "Red de seguridad bien. No se ha fusionado nada (--verificar)."
}

# Paso 2: el squash en la rama de desarrollo local, sin subir.
squash() {
  git merge -q --ff-only "origin/$RAMA"
  git merge --squash -q "issue-$N" >/dev/null || { deshacer; falla "conflicto en el squash (no debería: issue-$N ya trae $RAMA)"; }
  git commit -q -m "$MENSAJE" || { deshacer; falla "no hay nada que fusionar"; }
}

# Paso 4: sale con 1 si el push se rechaza (alguien ha subido algo entre medias).
# Se llama con &&, así que corre sin set -e: cada orden se comprueba a mano.
subir_desarrollo() {
  local salida
  if salida="$(git push -q origin "$RAMA" 2>&1)"; then return 0; fi
  echo "$salida" | grep -v '^remote:' >&2 || true
  echo "El push se ha rechazado: alguien ha subido algo a $RAMA. Se vuelve a empezar." >&2
  return 1
}

# Paso 5: lo subido es lo que hay en issue-N.
comprobar_fusion() {
  git fetch -q origin
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse "origin/$RAMA")" ]] || falla "el push a $RAMA no ha llegado; no se cierra nada"
  git diff --quiet "origin/$RAMA" "issue-$N" || falla "origin/$RAMA e issue-$N no coinciden después de la fusión; no se cierra nada"
  SHA="$(git rev-parse --short HEAD)"; readonly SHA
}

# Paso 6: lo único que no se hace hasta que la fusión está comprobada.
cerrar_y_limpiar() {
  github issue close "$N" "<!-- factory -->
### Cerrado
- **Fusionado en \`$RAMA\`**: $SHA $MENSAJE
- **Red de seguridad** (\`factory.verificar\`, en un clon limpio, antes del push): bien."
  limpiar
  empujar . --delete "issue-$N"
}

# --descartar: cerrar sin fusionar. La rama remota se conserva, por si se reabre.
descartar() {
  paso "Cerrar el issue $N sin fusionar"
  [[ ! -d "$WT" || -z "$(git -C "$WT" status --porcelain)" ]] || falla "el worktree $WT tiene cambios sin commit"
  github issue close "$N" --not-planned "<!-- factory -->
### Cerrado sin fusionar
- La persona ha pedido cerrarlo sin fusionar. La rama \`issue-$N\` se conserva en GitHub."
  limpiar
  echo "Issue $N cerrado sin fusionar; origin/issue-$N se conserva"
}

# Tarjeta a Hecho y fuera el worktree, la rama local y el sandbox.
limpiar() {
  factory/tablero.sh --mover "$N" Hecho >/dev/null
  if [[ -d "$WT" ]]; then git worktree remove "$WT"; fi
  git worktree prune
  if existe_ref "refs/heads/issue-$N"; then git branch -q -D "issue-$N"; fi
  sandbox sandbox rm "issue-$N" >/dev/null 2>&1 || true
}

# =====================================================================================
# Bajo nivel
# =====================================================================================
leer_argumentos() {
  case "${1:-}" in -h|--help|help) ayuda; exit 0 ;; esac
  [[ "${1:-}" =~ ^[0-9]+$ ]] || uso
  case "${2:-}" in
    "") MODO=cerrar ;;
    --verificar) MODO=verificar ;;
    --descartar) MODO=descartar ;;
    *) uso ;;
  esac
  N="$1"
  readonly N MODO
}
uso() { ayuda >&2; exit 2; }

readonly E_CONFLICTO=3 E_VERIFICAR=4
# parar CÓDIGO MENSAJE: como falla, pero con un código de salida propio.
parar() { local c="$1"; shift; echo "ERROR: $*" >&2; exit "$c"; }

# Deja la rama de desarrollo local como en el remoto (deshace el squash).
deshacer() { git reset -q --hard "origin/$RAMA"; }
paso() { echo "== $*"; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/cerrar.sh N [--verificar | --descartar]

Cierra el issue N después de que la persona lo haya revisado: trae la rama de
desarrollo a issue-N, hace git merge --squash, pasa la red de seguridad antes
del push, sube, cierra el issue y borra su rama, su worktree y su sandbox.

  --verificar   solo trae la rama de desarrollo y pasa las pruebas; no fusiona nada
  --descartar   cierra el issue sin fusionar («not planned»): tarjeta a Hecho y fuera
                el worktree, la rama local y el sandbox; la rama remota se conserva

Salida: 0 bien, 1 falla, 2 uso, 3 conflicto al traer la rama de desarrollo,
4 la red de seguridad falla.

Se lanza desde la carpeta principal, en la rama de desarrollo. Lo lanza
/do-factory-cerrar.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
