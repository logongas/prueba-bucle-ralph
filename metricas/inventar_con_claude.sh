#!/usr/bin/env bash
# Inventa los datos que faltan en un JSON de telemetría de telemetria_repo.sh llamando a
# Claude Code (claude -p) con el prompt prompt-inventar-datos.md.
#
# Uso:
#   ./inventar_con_claude.sh <telemetria-xxx.json> [--nuevos-reales]
#
#   --nuevos-reales  el JSON se acaba de generar: borra su <nombre>.reales.json para que
#                    se copie de nuevo (si no, se inventaría sobre la copia antigua)
#
# Acaba con error si, al terminar Claude, el JSON no tiene datos_inventados: true.
# Al final añade a cada issue su calidad_cambio (calidad_cambio.py), también si ya estaban inventados.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(cd "$DIR/.." && pwd)"
USO="Uso: $0 <telemetria-xxx.json> [--nuevos-reales]"
FICHERO="$(realpath "${1:?$USO}")"
[[ -f "$FICHERO" ]] || { echo "No existe $FICHERO" >&2; exit 2; }
REALES="${FICHERO%.json}.reales.json"

if [[ "${2:-}" == "--nuevos-reales" && -f "$REALES" ]]; then
  echo "Borrando la copia antigua de los datos reales: $REALES" >&2
  rm -f "$REALES"
fi

if [[ "$(jq -r '.datos_inventados' "$FICHERO")" == "true" ]]; then
  echo "$FICHERO ya tiene datos inventados; solo recalculo calidad_cambio" >&2
  python3 -I "$DIR/calidad_cambio.py" "$FICHERO"
  exit 0
fi

command -v claude >/dev/null || { echo "No encuentro claude (Claude Code) en el PATH" >&2; exit 1; }

REL="$(realpath --relative-to="$RAIZ" "$FICHERO")"
PROMPT="Lee metricas/prompt-inventar-datos.md y aplícalo a $REL.
Si metricas/inventar_datos.py ya existe, úsalo tal cual (python3 -I metricas/inventar_datos.py $REL);
cámbialo solo si falla o sus comprobaciones no pasan con este fichero, y sin romperlo para los demás.
No preguntes nada: trabaja sin intervención hasta que el fichero tenga datos_inventados: true,
y acaba con el resumen que pide el prompt."

echo "Llamando a Claude Code para inventar los datos de $REL (puede tardar unos minutos)..." >&2
cd "$RAIZ"
claude -p "$PROMPT" \
  --permission-mode acceptEdits \
  --allowedTools "Read" "Edit" "Write" "Glob" "Grep" \
    "Bash(python3:*)" "Bash(jq:*)" "Bash(cp:*)" "Bash(ls:*)" "Bash(head:*)" "Bash(wc:*)"

if [[ "$(jq -r '.datos_inventados' "$FICHERO")" != "true" ]]; then
  echo "ERROR: Claude ha terminado pero $REL sigue sin datos inventados" >&2
  exit 1
fi
echo "Datos inventados en $REL" >&2
python3 -I "$DIR/calidad_cambio.py" "$FICHERO"
