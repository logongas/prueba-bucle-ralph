#!/usr/bin/env bash
# Decide si Claude ha acabado bien. Si no, falla mostrando solo el motivo del error,
# nunca el JSON entero ni la conversación.
#
# Variables de entorno (todas obligatorias):
#   FICHERO_RESULTADO  JSON que ha dejado "claude -p --output-format json".
#   FICHERO_ERRORES    Su salida de error.
#   CODIGO_CLAUDE      Su código de salida.

set -euo pipefail

: "${FICHERO_RESULTADO:?falta la variable FICHERO_RESULTADO}"
: "${FICHERO_ERRORES:?falta la variable FICHERO_ERRORES}"
: "${CODIGO_CLAUDE:?falta la variable CODIGO_CLAUDE}"

# El motivo se escribe en una sola línea, recortado y escapado, para que nada de su texto
# pueda interpretarse como una orden del workflow.
fallar() {
  local motivo
  motivo=$(printf '%s' "$1" | tr '\r\n' '  ')
  motivo=${motivo:0:500}
  printf '::error::%s\n' "${motivo//'%'/%25}"
  exit 1
}

# -s: el fichero tiene que ser exactamente un objeto de resultado.
if ! jq -es 'length == 1 and (.[0] | type == "object" and (.is_error | type == "boolean"))' \
  "$FICHERO_RESULTADO" >/dev/null 2>&1; then
  detalle=$(tail -n 5 "$FICHERO_ERRORES" 2>/dev/null || true)
  fallar "Claude no ha dejado un resultado (código de salida $CODIGO_CLAUDE). ${detalle:-Sin mensaje de error.}"
fi

if jq -e '.is_error' "$FICHERO_RESULTADO" >/dev/null; then
  fallar "Claude ha fallado: $(jq -r '
    [.subtype, (.api_error_status | if . == null then empty else "HTTP \(.)" end), (.errors[]?), .result]
    | map(select(. != null and . != "success") | tostring) | join(" · ")' "$FICHERO_RESULTADO")"
fi

[[ $CODIGO_CLAUDE == 0 ]] || fallar "Claude ha terminado con el código de salida $CODIGO_CLAUDE."

echo "Claude ha acabado sin errores."
