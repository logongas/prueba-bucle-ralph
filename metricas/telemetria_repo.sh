#!/usr/bin/env bash
# Genera el JSON de telemetría de un repositorio de git, un "issue" por commit de una rama.
#
# Uso:
#   ./telemetria_repo.sh <url del repositorio> [rama] [nº de commits] [procesos en paralelo]
#
#   rama        por defecto develop (si no existe, la rama por defecto del repositorio)
#   nº commits  cuántos commits analizar, los primeros (los más antiguos) de la rama;
#               por defecto y como mucho 10000
#   paralelo    por defecto el nº de CPUs
#
# Ejemplo:
#   ./telemetria_repo.sh https://github.com/educaflow/secretaria-virtual develop
#   -> metricas/telemetria-educaflow-secretaria-virtual.json
#
# Clona (o actualiza) el repositorio en metricas/repos/<propietario>-<repo>, recorre los
# commits de la rama sin merges, del más antiguo al más nuevo, y llama a commit_datos.py
# con cada uno. Los datos que no salen de git (IA, tiempos, fases, cobertura...) quedan a
# cero; al final se inventan llamando a Claude Code (inventar_con_claude.sh, con el prompt
# prompt-inventar-datos.md) y se añade a cada issue su calidad_cambio (la diferencia con el
# commit anterior, calidad_cambio.py). Con SIN_INVENTAR=1 no se inventan y quedan a cero.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USO="Uso: $0 <url del repositorio> [rama] [nº de commits, máximo 10000] [procesos en paralelo]"
URL="${1:?$USO}"
RAMA="${2:-develop}"
MAX_COMMITS=10000
N_COMMITS="${3:-$MAX_COMMITS}"
PARALELO="${4:-$(nproc 2>/dev/null || echo 4)}"
if ! [[ "$N_COMMITS" =~ ^[0-9]+$ ]] || (( 10#$N_COMMITS < 1 )); then
  echo "El nº de commits tiene que ser un número entero mayor que 0: $N_COMMITS" >&2; echo "$USO" >&2; exit 2
fi
N_COMMITS=$((10#$N_COMMITS))
if (( N_COMMITS > MAX_COMMITS )); then
  echo "Como mucho se analizan $MAX_COMMITS commits; uso $MAX_COMMITS en vez de $N_COMMITS" >&2
  N_COMMITS=$MAX_COMMITS
fi

# propietario y repositorio de la URL (https://host/a/b(.git) o git@host:a/b(.git))
RUTA="$(printf '%s' "$URL" | sed -E 's#\.git/?$##; s#/+$##; s#^[a-z]+://[^/]+/##; s#^[^@]+@[^:]+:##')"
REPO_NOMBRE="$(basename "$RUTA")"
PROPIETARIO="$(basename "$(dirname "$RUTA")")"
[[ "$PROPIETARIO" == "." || -z "$PROPIETARIO" ]] && NOMBRE="$REPO_NOMBRE" || NOMBRE="$PROPIETARIO-$REPO_NOMBRE"

CLON="$DIR/repos/$NOMBRE"
SALIDA="$DIR/telemetria-$NOMBRE.json"
CACHE="$DIR/repos/$NOMBRE.cache.sqlite"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mkdir -p "$DIR/repos"
if [[ -d "$CLON/.git" || -f "$CLON/HEAD" ]]; then
  echo "Actualizando $CLON" >&2
  git -C "$CLON" fetch --quiet --prune origin
else
  echo "Clonando $URL en $CLON" >&2
  git clone --quiet --no-checkout "$URL" "$CLON"
fi

REF="origin/$RAMA"
if ! git -C "$CLON" rev-parse --verify --quiet "$REF" >/dev/null; then
  RAMA="$(git -C "$CLON" symbolic-ref --short refs/remotes/origin/HEAD | sed 's#^origin/##')"
  echo "No existe la rama ${2:-develop}; uso la rama por defecto: $RAMA" >&2
  REF="origin/$RAMA"
fi

# los N_COMMITS primeros (los más antiguos) de la rama
git -C "$CLON" rev-list --reverse --no-merges "$REF" > "$TMP/todos"
EN_RAMA=$(wc -l < "$TMP/todos")
head -n "$N_COMMITS" "$TMP/todos" > "$TMP/commits"
TOTAL=$(wc -l < "$TMP/commits")
echo "$EN_RAMA commits en $RAMA; se analizan los $TOTAL primeros con $PARALELO procesos" >&2

# Primero el último commit solo: llena la caché con casi todos los ficheros actuales
# (así los procesos en paralelo no analizan todos lo mismo a la vez).
python3 -I "$DIR/commit_datos.py" "$CLON" "$(tail -1 "$TMP/commits")" --cache "$CACHE" > /dev/null

export DIR CLON CACHE TMP TOTAL
nl -ba -w6 -nrz "$TMP/commits" | xargs -P "$PARALELO" -L 1 bash -c '
  python3 -I "$DIR/commit_datos.py" "$CLON" "$1" --cache "$CACHE" > "$TMP/$0.json"
  n=$((10#$0)); (( n % 25 == 0 || n == TOTAL )) && echo "  $n/$TOTAL" >&2 || true
'

# Une los commits en orden; "issue" es la posición del commit en la rama (1, 2, 3...)
ls "$TMP"/[0-9]*.json | sort | xargs cat | jq -s \
  --arg url "$URL" --arg rama "$RAMA" --arg nombre "$NOMBRE" --arg generado "$(date -Iseconds)" --argjson en_rama "$EN_RAMA" '
  {
    repositorio: $url, nombre: $nombre, rama: $rama, generado: $generado,
    commits_en_rama: $en_rama, commits_analizados: length,
    datos_inventados: false,
    notas: [
      "Un issue por commit de la rama, sin merges, del más antiguo al más nuevo. issue = posición; numero_issue = el #N del asunto, si lo tiene.",
      "Los campos listados en por_inventar de cada issue están a cero: no salen de git. Se rellenan con prompt-inventar-datos.md.",
      "calidad: solo Java de src/main/java (o de java/ en la raíz, como Tomcat). complejidad aproximada desde el fuente (if/for/while/case/catch/&&/||/?); duplicación aproximada (ventanas de 8 líneas normalizadas repetidas)."
    ],
    issues: (to_entries | map({issue: (.key + 1)} + .value))
  }' > "$SALIDA"

echo "Escrito $SALIDA ($(jq '.issues | length' "$SALIDA") issues)" >&2

if [[ "${SIN_INVENTAR:-0}" != "1" ]]; then
  "$DIR/inventar_con_claude.sh" "$SALIDA" --nuevos-reales
else
  python3 -I "$DIR/calidad_cambio.py" "$SALIDA"
fi
