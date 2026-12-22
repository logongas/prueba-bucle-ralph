#!/usr/bin/env bash
# Para todos los servicios.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

# Solo para lo que arrancó start (los pids de .run/), nunca lo que otro proyecto tenga en esos puertos.
for s in back front; do
    [ -f ".run/$s.pid" ] || continue
    pid=$(cat ".run/$s.pid")
    if [ -d "/proc/$pid" ] && [ "$(readlink "/proc/$pid/cwd")" != "${PWD}" ] && [ "$(readlink "/proc/$pid/cwd")" != "$PWD/cliente" ]; then
        rm -f ".run/$s.pid"   # el pid se ha reutilizado: no es nuestro
        continue
    fi
    kill -TERM -- "-$pid" 2>/dev/null || true
    for _ in $(seq 1 50); do kill -0 -- "-$pid" 2>/dev/null || break; sleep 0.2; done
    kill -KILL -- "-$pid" 2>/dev/null || true
    rm -f ".run/$s.pid"
done
