#!/usr/bin/env bash
# Cierra un issue de la fábrica: lo fusiona en la rama de desarrollo y lo cierra.
# Lo lanza /do-factory-cerrar después de que la persona haya revisado el issue.
# Se lanza desde la carpeta principal del repositorio, que está en factory.rama.
#
#   factory/cerrar.sh N               todo
#   factory/cerrar.sh N --verificar   solo traer la rama de desarrollo y pasar las pruebas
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
set -euo pipefail

INTENTOS=3

main() {
  leer_argumentos "$@"
  preparar
  comprobar
  local intento
  for intento in $(seq 1 "$INTENTOS"); do
    paso "1. issue-$N al día y con $rama (intento $intento)"
    issue_al_dia_con_desarrollo
    if (( solo_verificar )); then solo_red_de_seguridad; exit 0; fi

    paso "2. git merge --squash issue-$N en $rama: $mensaje"
    squash

    paso "3. Red de seguridad sobre $rama con el squash, antes del push"
    factory/verificar.sh "$rama" "$logs/verificar.log" \
      || { deshacer; falla "la red de seguridad falla (salida en $logs/verificar.log). No se ha subido nada"; }

    paso "4. Push de $rama"
    subir_desarrollo && break
    deshacer
    (( intento < INTENTOS )) || falla "tres intentos sin poder subir $rama"
  done

  paso "5. Comprobar la fusión"
  comprobar_fusion

  paso "6. Cerrar el issue y limpiar"
  cerrar_y_limpiar
  echo "Issue $N cerrado: $sha $mensaje"
}

# --- Los pasos ---------------------------------------------------------------------
comprobar() {
  [[ "$(git branch --show-current)" == "$rama" ]] || falla "la carpeta principal tiene que estar en $rama"
  [[ -z "$(git status --porcelain)" ]] || falla "la carpeta principal tiene cambios sin commit"
  [[ "$(github issue state "$N")" == "OPEN" ]] || falla "el issue $N no está abierto"
  mensaje="feat(#$N): $(github issue title "$N")"
}

# Paso 1: issue-N al día con GitHub y con la rama de desarrollo, en su worktree.
issue_al_dia_con_desarrollo() {
  git fetch -q --prune origin
  git show-ref -q --verify "refs/remotes/origin/issue-$N" || falla "no existe origin/issue-$N"
  git show-ref -q --verify "refs/heads/issue-$N" || git branch -q "issue-$N" "origin/issue-$N"
  [[ -d "$wt" ]] || git worktree add -q "$wt" "issue-$N"
  [[ -z "$(git -C "$wt" status --porcelain)" ]] || falla "el worktree $wt tiene cambios sin commit"
  git -C "$wt" merge -q --ff-only "origin/issue-$N" 2>/dev/null \
    || git merge-base --is-ancestor "origin/issue-$N" "issue-$N" \
    || falla "issue-$N y origin/issue-$N se han separado: resolverlo a mano en $wt"
  if ! git -C "$wt" merge -q --no-edit "origin/$rama" >/dev/null 2>&1; then
    git -C "$wt" merge --abort
    falla "conflicto al traer $rama a issue-$N. Resolverlo con /do-factory-conflictos $N y volver a lanzar"
  fi
  git -C "$wt" push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true
}

# --verificar: la red de seguridad sobre issue-N, sin fusionar nada.
solo_red_de_seguridad() {
  paso "Red de seguridad sobre issue-$N"
  factory/verificar.sh "issue-$N" "$logs/verificar.log" || falla "la red de seguridad falla (salida en $logs/verificar.log)"
  echo "Red de seguridad bien. No se ha fusionado nada (--verificar)."
}

# Paso 2: el squash en la rama de desarrollo local, sin subir.
squash() {
  git merge -q --ff-only "origin/$rama"
  git merge --squash -q "issue-$N" >/dev/null || { deshacer; falla "conflicto en el squash (no debería: issue-$N ya trae $rama)"; }
  git commit -q -m "$mensaje" || { deshacer; falla "no hay nada que fusionar"; }
}

# Paso 4: sale con 1 si el push se rechaza (alguien ha subido algo entre medias).
subir_desarrollo() {
  local salida
  if salida="$(git push -q origin "$rama" 2>&1)"; then return 0; fi
  echo "$salida" | grep -v '^remote:' >&2 || true
  echo "El push se ha rechazado: alguien ha subido algo a $rama. Se vuelve a empezar." >&2
  return 1
}

# Paso 5: lo subido es lo que hay en issue-N.
comprobar_fusion() {
  git fetch -q origin
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse "origin/$rama")" ]] || falla "el push a $rama no ha llegado; no se cierra nada"
  git diff --quiet "origin/$rama" "issue-$N" || falla "origin/$rama e issue-$N no coinciden después de la fusión; no se cierra nada"
  sha="$(git rev-parse --short HEAD)"
}

# Paso 6: lo único que no se hace hasta que la fusión está comprobada.
cerrar_y_limpiar() {
  github issue close "$N" "<!-- factory -->
### Cerrado
- **Fusionado en \`$rama\`**: $sha $mensaje
- **Red de seguridad** (\`factory.verificar\`, en un clon limpio, antes del push): bien."
  factory/tablero.sh --mover "$N" Hecho >/dev/null
  if [[ -d "$wt" ]]; then git worktree remove "$wt"; fi
  git worktree prune
  git branch -q -D "issue-$N"
  git push -q origin --delete "issue-$N" 2>&1 | grep -v '^remote:' || true
  sandbox sandbox rm "issue-$N" >/dev/null 2>&1 || true
}

# --- Bajo nivel ----------------------------------------------------------------------
leer_argumentos() {
  case "${1:-}" in -h|--help|help) ayuda; exit 0 ;; esac
  [[ "${1:-}" =~ ^[0-9]+$ ]] || { ayuda >&2; exit 2; }
  case "${2:-}" in
    "") solo_verificar=0 ;;
    --verificar) solo_verificar=1 ;;
    *) ayuda >&2; exit 2 ;;
  esac
  N="$1"
}

preparar() {
  local raiz cfg
  raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
  principal="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"
  cd "$principal"
  U="$principal/factory/util"
  cfg="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))')"
  rama="$(jq -r '.factory.rama' <<<"$cfg")"
  wt="$(dirname "$principal")/$(basename "$principal")-wt-issue-$N"
  logs=".factory/issue-$N"; mkdir -p "$logs"
}

# Deja la rama de desarrollo local como en el remoto (deshace el squash).
deshacer() { git reset -q --hard "origin/$rama"; }
paso() { echo "== $*"; }
falla() { echo "ERROR: $*" >&2; exit 1; }
github() { "$U/github.sh" "$@"; }
sandbox() { "$U/sandbox.sh" "$@"; }

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/cerrar.sh N [--verificar]

Cierra el issue N después de que la persona lo haya revisado: trae la rama de
desarrollo a issue-N, hace git merge --squash, pasa la red de seguridad antes
del push, sube, cierra el issue y borra su rama, su worktree y su sandbox.

  --verificar   solo trae la rama de desarrollo y pasa las pruebas; no fusiona nada

Se lanza desde la carpeta principal, en la rama de desarrollo. Lo lanza
/do-factory-cerrar.
FIN
}

main "$@"; exit
