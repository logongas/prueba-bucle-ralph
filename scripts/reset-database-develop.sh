#!/usr/bin/env bash
# La app no tiene base de datos (las tareas están en la memoria del servidor): no hay nada que borrar.
set -euo pipefail

echo "La app no tiene base de datos: no hay nada que borrar. Las tareas se pierden al parar el servidor (just stop)"
