#!/usr/bin/env bash
# Cierra un issue de la fábrica: fusiona su rama en la de desarrollo y lo cierra.
# Lo lanza /do-factory-cerrar después de que la persona haya revisado el issue.
#
#   factory/cerrar.sh N               todo
#   factory/cerrar.sh N --verificar   solo la red de seguridad (no fusiona ni cierra)
#
# En este orden, y parando en el primer fallo:
#   1. La rama issue-N al día: con lo que haya en GitHub y con factory.rama.
#   2. Red de seguridad: las órdenes de factory.verificar en un sandbox nuevo,
#      clonado de issue-N (así se prueba también que compila desde cero).
#   3. git merge --squash en factory.rama, commit "feat(#N): <título>" y push.
#   4. Comprobar la fusión: origin/<rama> y issue-N no se diferencian.
#   5. Solo entonces: cerrar el issue, tarjeta a Hecho, borrar la rama issue-N
#      (local y remota) y el sandbox issue-N.
# Si falla algo antes del 5, la rama issue-N y el issue se quedan como están.
set -euo pipefail

N="${1:?Uso: $0 N [--verificar]}"
solo_verificar=0; [[ "${2:-}" == "--verificar" ]] && solo_verificar=1

raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$raiz"
cfg="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))')"
rama="$(jq -r '.factory.rama' <<<"$cfg")"
plantilla="$(jq -r '.factory.plantilla' <<<"$cfg")"
mapfile -t verificar < <(jq -r '.factory.verificar[]?' <<<"$cfg")
dueno="$(gh repo view --json owner --jq .owner.login)"
sb="cierre-$N"
dir_logs=".factory/issue-$N"; mkdir -p "$dir_logs"
log_verificar="$dir_logs/verificar.log"

paso() { echo "== $*"; }
falla() { echo "ERROR: $*" >&2; exit 1; }

# --- 0. Comprobaciones ---------------------------------------------------------
[[ -z "$(git status --porcelain)" ]] || falla "el checkout tiene cambios sin commit"
[[ "$(gh issue view "$N" --json state --jq .state)" == "OPEN" ]] || falla "el issue $N no está abierto"
(( ${#verificar[@]} )) || falla "agents.config.js no tiene factory.verificar"
titulo="$(gh issue view "$N" --json title --jq .title)"

# --- 1. La rama issue-N al día -----------------------------------------------
paso "1. Rama issue-$N al día"
git fetch -q origin
git show-ref -q --verify "refs/remotes/origin/issue-$N" || falla "no existe origin/issue-$N"
if git show-ref -q --verify "refs/heads/issue-$N"; then
  git switch -q "issue-$N"
  git merge -q --ff-only "origin/issue-$N" 2>/dev/null \
    || git merge-base --is-ancestor "origin/issue-$N" HEAD \
    || falla "issue-$N y origin/issue-$N se han separado: resolverlo a mano"
else
  git switch -q -c "issue-$N" "origin/issue-$N"
fi
if ! git merge -q --no-edit "origin/$rama"; then
  git merge --abort
  falla "conflicto al traer $rama a issue-$N: resolverlo a mano (git merge origin/$rama) y volver a lanzar"
fi
git push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true

# --- 2. Red de seguridad en un sandbox nuevo ---------------------------------
paso "2. Red de seguridad en el sandbox $sb (clon limpio de issue-$N)"
sbx ls | awk '{print $1}' | grep -qx "$sb" && sbx rm --force "$sb" >/dev/null
sbx --no-input create --clone --name "$sb" -t "$plantilla" --pull never --no-progress claude . >/dev/null
: > "$log_verificar"
ok=1
for orden in "${verificar[@]}"; do
  echo "\$ $orden" | tee -a "$log_verificar"
  if ! timeout 3600 sbx exec "$sb" bash -lc "cd '$raiz' && $orden" >> "$log_verificar" 2>&1; then
    ok=0; echo "   → FALLA" | tee -a "$log_verificar"; break
  fi
  echo "   → bien" | tee -a "$log_verificar"
done
sbx rm --force "$sb" >/dev/null
git switch -q "$rama"
(( ok )) || falla "la red de seguridad falla (salida en $log_verificar). No se ha fusionado nada"
(( solo_verificar )) && { echo "Red de seguridad bien. No se ha fusionado nada (--verificar)."; exit 0; }

# --- 3. Squash en la rama de desarrollo --------------------------------------
mensaje="feat(#$N): $titulo"
paso "3. git merge --squash issue-$N en $rama: $mensaje"
git merge -q --ff-only "origin/$rama"
deshacer() { git reset -q --hard "origin/$rama"; }
git merge --squash -q "issue-$N" >/dev/null || { deshacer; falla "conflicto en el squash; $rama se queda como en el remoto"; }
git commit -q -m "$mensaje" || { deshacer; falla "no hay nada que fusionar"; }
git push -q origin "$rama" 2>&1 | grep -v '^remote:' || true

# --- 4. Comprobar la fusión ----------------------------------------------------
paso "4. Comprobar la fusión"
git fetch -q origin
[[ "$(git rev-parse HEAD)" == "$(git rev-parse "origin/$rama")" ]] || { deshacer; falla "el push a $rama no ha llegado; no se cierra nada"; }
git diff --quiet "origin/$rama" "issue-$N" || falla "origin/$rama e issue-$N no coinciden después de la fusión; no se cierra nada"
sha="$(git rev-parse --short HEAD)"

# --- 5. Cerrar ---------------------------------------------------------------
paso "5. Cerrar el issue y limpiar"
gh issue close "$N" -r completed -c "<!-- factory -->
### Cerrado
- **Fusionado en \`$rama\`**: $sha $mensaje
- **Red de seguridad**: $(printf '`%s` ' "${verificar[@]}")→ bien, en un clon limpio." >/dev/null
factory/tablero.sh --mover "$N" Hecho >/dev/null
git branch -q -D "issue-$N"
git push -q origin --delete "issue-$N" 2>&1 | grep -v '^remote:' || true
sbx ls | awk '{print $1}' | grep -qx "issue-$N" && sbx rm --force "issue-$N" >/dev/null || true
echo "Issue $N cerrado: $sha $mensaje"
