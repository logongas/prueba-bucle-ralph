#!/usr/bin/env bash
# Instala todo lo que necesita la app para compilar, arrancar y probarse, menos los runtimes (Java, Node y Google Chrome).
# Se puede repetir: lo que ya está no se toca. Si falta un runtime, falla y dice cuál.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

usar_java_25
if ! node -e 'const [a, b] = process.versions.node.split(".").map(Number);
    process.exit((a === 20 && b >= 19) || (a === 22 && b >= 12) || a >= 24 ? 0 : 1)' 2>/dev/null; then
    echo "Hace falta Node ^20.19, ^22.12 o >=24 (lo pide Angular 21)" >&2
    exit 1
fi
# Los tests del cliente (Karma) lo buscan igual: CHROME_BIN o, si no, google-chrome.
if ! command -v "${CHROME_BIN:-google-chrome}" >/dev/null; then
    echo "Hace falta Google Chrome, para los tests del cliente" >&2
    exit 1
fi

echo "Dependencias del servidor..."
(cd servidor && ./mvnw -q -B dependency:go-offline)

echo "Dependencias del cliente..."
cd cliente
dependencias_cliente

echo "Navegador de los tests e2e..."
# Sin la limpieza de Playwright, que borra de la caché común navegadores de otros proyectos.
PLAYWRIGHT_SKIP_BROWSER_GC=1 npx playwright install chromium
# Que esté bajado no basta: le pueden faltar librerías del sistema, y solo se sabe al abrirlo.
abre_chromium() {
    node -e 'require("@playwright/test").chromium.launch().then(b => b.close()).catch(e => { console.error(e.message); process.exit(1); })'
}
if ! error=$(abre_chromium 2>&1); then
    if [ "$(id -u)" -ne 0 ] && ! sudo -n true 2>/dev/null; then
        echo "$error" >&2
        echo "No se puede abrir el Chromium de Playwright. Si le faltan librerías, lanza: cd cliente && sudo env PATH=\"\$PATH\" npx playwright install-deps chromium" >&2
        exit 1
    fi
    npx playwright install-deps chromium
    abre_chromium
fi
echo "Todo instalado"
