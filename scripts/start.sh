#!/usr/bin/env bash
# Arranca todos los servicios en segundo plano (logs en .run/<servicio>.log); vuelve cuando responden.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

usar_java_25

jar=$(find servidor/target -maxdepth 1 -name '*.jar' 2>/dev/null | head -1)
if [ -z "$jar" ] || [ ! -d cliente/node_modules ]; then
    echo "La app no está compilada: lanza antes just build" >&2
    exit 1
fi
for puerto in "$back_port" "$front_port"; do
    if puerto_ocupado "$puerto"; then
        echo "El puerto $puerto ya está ocupado (¿la app ya está arrancada? míralo con just info)" >&2
        exit 1
    fi
done

mkdir -p .run
# setsid: cada servicio en su grupo de procesos, para que stop pare también a sus hijos.
setsid java -jar "$jar" --server.port="$back_port" >.run/back.log 2>&1 </dev/null &
echo $! >.run/back.pid
(cd cliente && exec setsid npx ng serve --port "$front_port") >.run/front.log 2>&1 </dev/null &
echo $! >.run/front.pid

for _ in $(seq 1 120); do
    if curl -sf -o /dev/null "$back_url/health" && curl -sf -o /dev/null "$front_url"; then
        echo "App arrancada: $front_url"
        exit 0
    fi
    for s in back front; do
        kill -0 "$(cat .run/$s.pid)" 2>/dev/null || { echo "$s no ha arrancado: mira .run/$s.log" >&2; scripts/stop.sh; exit 1; }
    done
    sleep 1
done
echo "La app no responde: mira .run/" >&2
scripts/stop.sh
exit 1
