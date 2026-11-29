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

N="${1:?Uso: $0 N [--verificar]}"
solo_verificar=0; [[ "${2:-}" == "--verificar" ]] && solo_verificar=1

raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
principal="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"
cd "$principal"
cfg="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))')"
rama="$(jq -r '.factory.rama' <<<"$cfg")"
wt="$(dirname "$principal")/$(basename "$principal")-wt-issue-$N"
logs=".factory/issue-$N"; mkdir -p "$logs"

paso() { echo "== $*"; }
falla() { echo "ERROR: $*" >&2; exit 1; }

# --- 0. Comprobaciones ---------------------------------------------------------
[[ "$(git branch --show-current)" == "$rama" ]] || falla "la carpeta principal tiene que estar en $rama"
[[ -z "$(git status --porcelain)" ]] || falla "la carpeta principal tiene cambios sin commit"
[[ "$(gh issue view "$N" --json state --jq .state)" == "OPEN" ]] || falla "el issue $N no está abierto"
titulo="$(gh issue view "$N" --json title --jq .title)"
mensaje="feat(#$N): $titulo"

for intento in 1 2 3; do
  # --- 1. issue-N al día y con la rama de desarrollo ---------------------------
  paso "1. issue-$N al día y con $rama (intento $intento)"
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

  if (( solo_verificar )); then
    paso "Red de seguridad sobre issue-$N"
    factory/verificar.sh "issue-$N" "$logs/verificar.log" || falla "la red de seguridad falla (salida en $logs/verificar.log)"
    echo "Red de seguridad bien. No se ha fusionado nada (--verificar)."; exit 0
  fi

  # --- 2. Squash en la rama de desarrollo local --------------------------------
  paso "2. git merge --squash issue-$N en $rama: $mensaje"
  git merge -q --ff-only "origin/$rama"
  deshacer() { git reset -q --hard "origin/$rama"; }
  git merge --squash -q "issue-$N" >/dev/null || { deshacer; falla "conflicto en el squash (no debería: issue-$N ya trae $rama)"; }
  git commit -q -m "$mensaje" || { deshacer; falla "no hay nada que fusionar"; }

  # --- 3. Red de seguridad, antes del push --------------------------------------
  paso "3. Red de seguridad sobre $rama con el squash, antes del push"
  factory/verificar.sh "$rama" "$logs/verificar.log" || { deshacer; falla "la red de seguridad falla (salida en $logs/verificar.log). No se ha subido nada"; }

  # --- 4. Push -------------------------------------------------------------------
  paso "4. Push de $rama"
  if salida="$(git push -q origin "$rama" 2>&1)"; then
    break
  fi
  echo "$salida" | grep -v '^remote:' >&2 || true
  echo "El push se ha rechazado: alguien ha subido algo a $rama. Se vuelve a empezar." >&2
  deshacer
  (( intento < 3 )) || falla "tres intentos sin poder subir $rama"
done

# --- 5. Comprobar la fusión ----------------------------------------------------
paso "5. Comprobar la fusión"
git fetch -q origin
[[ "$(git rev-parse HEAD)" == "$(git rev-parse "origin/$rama")" ]] || falla "el push a $rama no ha llegado; no se cierra nada"
git diff --quiet "origin/$rama" "issue-$N" || falla "origin/$rama e issue-$N no coinciden después de la fusión; no se cierra nada"
sha="$(git rev-parse --short HEAD)"

# --- 6. Cerrar -----------------------------------------------------------------
paso "6. Cerrar el issue y limpiar"
gh issue close "$N" -r completed -c "<!-- factory -->
### Cerrado
- **Fusionado en \`$rama\`**: $sha $mensaje
- **Red de seguridad** (\`factory.verificar\`, en un clon limpio, antes del push): bien." >/dev/null
factory/tablero.sh --mover "$N" Hecho >/dev/null
if [[ -d "$wt" ]]; then git worktree remove "$wt"; fi
git worktree prune
git branch -q -D "issue-$N"
git push -q origin --delete "issue-$N" 2>&1 | grep -v '^remote:' || true
sbx ls | awk '{print $1}' | grep -cx "issue-$N" >/dev/null && sbx rm --force "issue-$N" >/dev/null || true
echo "Issue $N cerrado: $sha $mensaje"
