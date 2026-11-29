#!/usr/bin/env bash
# Red de seguridad: pasa todas las pruebas de factory.verificar sobre una rama
# del host, en un sandbox nuevo (un clon limpio), y lo destruye al acabar.
#
#   factory/verificar.sh <rama> <log>
#
# <rama> es una rama local del host (issue-N, o la de desarrollo con un squash
# sin subir): el sandbox la trae del repositorio del host, que tiene montado en
# /run/sandbox/source, así que no hace falta que esté en GitHub ni activa.
# Escribe la salida de cada orden en <log>. Sale con 0 si pasan todas.
set -euo pipefail

ref="${1:?Uso: $0 <rama> <log>}"
log="${2:?Uso: $0 <rama> <log>}"

raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
principal="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"
cd "$principal"
cfg="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))')"
plantilla="$(jq -r '.factory.plantilla' <<<"$cfg")"
mapfile -t verificar < <(jq -r '.factory.verificar[]?' <<<"$cfg")
(( ${#verificar[@]} )) || { echo "agents.config.js no tiene factory.verificar" >&2; exit 2; }
git show-ref -q --verify "refs/heads/$ref" || { echo "No existe la rama local $ref" >&2; exit 2; }

sb="verificar-$(tr -c 'a-zA-Z0-9' '-' <<<"$ref" | sed 's/-*$//')"
mkdir -p "$(dirname "$log")"; : > "$log"
sbx ls | awk '{print $1}' | grep -cx "$sb" >/dev/null && sbx rm --force "$sb" >/dev/null
sbx --no-input create --clone --name "$sb" -t "$plantilla" --pull never --no-progress claude . >/dev/null
trap 'sbx rm --force "$sb" >/dev/null 2>&1 || true' EXIT

sbx exec "$sb" bash -lc "cd '$principal' && git fetch -q /run/sandbox/source '$ref' && git switch -q -C verificar FETCH_HEAD" >> "$log" 2>&1
echo "Rama $ref en $(sbx exec "$sb" git -C "$principal" log -1 --format='%h %s')" | tee -a "$log"
for orden in "${verificar[@]}"; do
  echo "\$ $orden" | tee -a "$log"
  if ! timeout 3600 sbx exec "$sb" bash -lc "cd '$principal' && $orden" >> "$log" 2>&1; then
    echo "   → FALLA" | tee -a "$log"; exit 1
  fi
  echo "   → bien" | tee -a "$log"
done
echo "Red de seguridad bien" | tee -a "$log"
