#!/usr/bin/env bash
# Comprueba que la app recién arrancada responde: "just info" da running en back y front, y sus URL
# responden 200. Se ejecuta en la carpeta del proyecto, después de "just start".
#
# Variables de entorno (opcionales; para probar en local con otros puertos):
#   URL_BACK   Por defecto http://localhost:8080/health
#   URL_FRONT  Por defecto http://localhost:4200

set -euo pipefail

fallo=0

info=$(just info)
printf '%s\n' "$info"
for servicio in back front; do
  if ! jq -e --arg s "$servicio" '.services[$s].running == true' >/dev/null <<<"$info"; then
    echo "::error::just info no da running en $servicio"
    fallo=1
  fi
done

for url in "${URL_BACK:-http://localhost:8080/health}" "${URL_FRONT:-http://localhost:4200}"; do
  # Sin respuesta, curl falla y deja el código 000.
  codigo=$(curl --silent --output /dev/null --max-time 30 --write-out '%{http_code}' "$url") || true
  echo "$url: $codigo"
  if [[ $codigo != 200 ]]; then
    echo "::error::$url no responde 200 (responde $codigo)"
    fallo=1
  fi
done

exit "$fallo"
