#!/usr/bin/env bash
# Compila todos los servicios.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

usar_java_25
(cd servidor && ./mvnw -q -DskipTests package)
(cd cliente && dependencias_cliente && npm run build)
