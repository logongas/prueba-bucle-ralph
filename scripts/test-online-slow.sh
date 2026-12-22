#!/usr/bin/env bash
# Tests e2e y de integración, con guion. Necesita la app arrancada: no la arranca.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

exigir_app_arrancada
salida=$(mktemp -d)
trap 'rm -rf "$salida"' EXIT
raiz=$PWD
cd cliente
codigo=0
E2E_BASE_URL="$front_url" PLAYWRIGHT_HTML_OPEN=never npx playwright test --output="$salida" || codigo=$?
# Los vídeos quedan en .run/videos/<test>.webm, los de la última ejecución.
rm -rf "$raiz/.run/videos"
mkdir -p "$raiz/.run/videos"
find "$salida" -name '*.webm' | while read -r v; do
    cp "$v" "$raiz/.run/videos/$(basename "$(dirname "$v")").webm"
done
exit $codigo
