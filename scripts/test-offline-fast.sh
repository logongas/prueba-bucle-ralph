#!/usr/bin/env bash
# Tests del código por sí solo, rápidos. No necesita la app arrancada.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

usar_java_25
mkdir -p .run
# Servidor y cliente no dependen uno del otro: van a la vez.
(cd servidor && ./mvnw test) >.run/test-servidor.log 2>&1 &
servidor=$!
(cd cliente && dependencias_cliente && npx ng test --no-watch --browsers=ChromeHeadless) >.run/test-cliente.log 2>&1 &
cliente=$!
fallo=0
wait $servidor || fallo=1
wait $cliente || fallo=1
cat .run/test-servidor.log .run/test-cliente.log
exit $fallo
