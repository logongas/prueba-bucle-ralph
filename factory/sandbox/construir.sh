#!/usr/bin/env bash
# Construye la plantilla del sandbox (el Dockerfile de esta carpeta) y la carga
# en sbx. El nombre sale de factory.plantilla en agents.config.js.
set -euo pipefail
raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$raiz"
plantilla="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(c.factory.plantilla)')"
util/sandbox.sh template build factory/sandbox "$plantilla"
echo "Plantilla cargada: $plantilla"
