#!/usr/bin/env bash
# Construye la plantilla del sandbox y la carga en sbx.
# El nombre sale de factory.plantilla en agents.config.js.
set -euo pipefail
raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$raiz"
plantilla="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(c.factory.plantilla)')"
tar="$(mktemp --suffix=.tar)"
trap 'rm -f "$tar"' EXIT
docker build -t "$plantilla" factory/sandbox
docker image save "$plantilla" -o "$tar"
sbx template load "$tar"
echo "Plantilla cargada: $plantilla"
