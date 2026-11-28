#!/usr/bin/env bash
# Dice qué planes de la carpeta de un issue están desfasados.
#
#   factory/planes-desfasados.sh <carpeta-del-issue>
#
# Un plan está desfasado si su source ha cambiado después de que se escribiera
# o repasara: su `revisado-contra` no es el último commit del source
# (git log -1 -- <source>). Ver factory/formatos.md, "Los planes".
#
# Escribe una línea por plan con source:
#   al día      spec.md (source prd.md)
#   desfasado   tareas.md (source spec.md: revisado-contra 3f2a9c1, último commit 8b11d04)
# y al final "desfasados: N". Sale con 0 aunque haya desfasados; con 2 si
# falta la carpeta. Se lanza desde la raíz del repositorio.
set -euo pipefail

carpeta="${1:?Uso: $0 <carpeta-del-issue>}"
carpeta="${carpeta%/}"
[[ -d "$carpeta" ]] || { echo "No existe la carpeta $carpeta" >&2; exit 2; }

# Valor de una clave de la cabecera YAML (entre las dos primeras líneas ---).
cabecera() {
  awk -v k="$2" 'NR==1 && $0!="---" {exit} NR>1 && $0=="---" {exit}
                 NR>1 && index($0, k":")==1 {sub("^"k":[ ]*",""); gsub(/^"|"$/,""); print; exit}' "$1"
}
# Los resource de sources que son ficheros de la carpeta (sin URL ni "/").
sources() {
  awk 'NR==1 && $0!="---" {exit} NR>1 && $0=="---" {exit}
       /^sources:/ {dentro=1; next}
       dentro && /^[^ -]/ {dentro=0}
       dentro && /resource:/ {sub(/.*resource:[ ]*/,""); gsub(/^"|"$/,""); print}' "$1" \
    | grep -Ev '^[A-Za-z][A-Za-z0-9+.-]*:|^/' || true
}

n=0
for plan in "$carpeta"/*.md; do
  [[ -e "$plan" ]] || continue
  [[ "$(cabecera "$plan" type)" == "plan" ]] || continue
  nombre="$(basename "$plan")"
  revisado="$(cabecera "$plan" revisado-contra)"
  while IFS= read -r src; do
    [[ -n "$src" ]] || continue
    ultimo="$(git log -1 --format=%H -- "$carpeta/$src" 2>/dev/null || true)"
    if [[ -z "$ultimo" ]]; then
      echo "desfasado   $nombre (source $src: no tiene ningún commit)"; n=$((n+1))
    elif [[ -z "$revisado" ]]; then
      echo "desfasado   $nombre (source $src: el plan no tiene revisado-contra; último commit ${ultimo:0:7})"; n=$((n+1))
    elif [[ "$revisado" != "$ultimo" ]]; then
      echo "desfasado   $nombre (source $src: revisado-contra ${revisado:0:7}, último commit ${ultimo:0:7})"; n=$((n+1))
    else
      echo "al día      $nombre (source $src)"
    fi
  done < <(sources "$plan")
done
echo "desfasados: $n"
