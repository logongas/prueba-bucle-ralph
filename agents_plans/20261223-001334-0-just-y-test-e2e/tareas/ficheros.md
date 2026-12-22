---
description: Contenido completo y probado de los scripts de just que cambian respecto a la plantilla estándar, y de playwright.config.ts y seed.spec.ts.
---

# Ficheros probados

Se probaron en una copia temporal de `developer` (25a0efc) con just 1.59.0, JDK 25, Node 24 y Playwright 1.66.1. Los `scripts/*.sh` llevan permiso de ejecución. Lo que no está aquí se deja como en `~/.claude/skills/k-just/plantilla/`.

En el `justfile`, el único cambio es quitar la línea `db_port    := env("DB_PORT", "5432")`: el proyecto no tiene base de datos.

## `scripts/lib/comun.sh`

```bash
# shellcheck shell=bash
# Código común de los scripts que lanza el justfile. Se carga con `source`, no se ejecuta.
# Las variables (back_port, front_port, db_port...) las exporta el justfile (`set export`).

: "${back_port:?Lanza el script con just, que exporta las variables}"
: "${front_port:?Lanza el script con just, que exporta las variables}"

# Datos de los servicios (los de la plantilla; cada proyecto pone los suyos).
back_url="http://localhost:${back_port}"
front_url="http://localhost:${front_port}"

# Sale con 0 si alguien escucha en el puerto $1.
# Con `ss` si está y funciona; si no (Git Bash en Windows no lo tiene), intenta conectarse con /dev/tcp de bash.
puerto_ocupado() {
    local salida
    if salida=$(ss -Hltn "sport = :$1" 2>/dev/null); then
        [ -n "$salida" ]
    else
        (exec 3<>"/dev/tcp/localhost/$1") 2>/dev/null
    fi
}

# Sale del script con error si la app no está arrancada.
exigir_app_arrancada() {
    puerto_ocupado "$back_port" || { echo "La app no está arrancada: lanza antes start" >&2; exit 1; }
}

# Para los scripts que aún no tienen código: falla, para que una receta vacía nunca parezca que pasa.
sin_implementar() {
    echo "ERROR: $(basename "$0") no está implementado" >&2
    exit 1
}

# JSON de los servicios, en una línea: es el formato del contrato, no se cambia (ver use-just.md).
# Recibe `running` (true o false) de back y front.
servicios_json() {
    local rb=",\"running\":$1" rf=",\"running\":$2"
    printf '{"services":{"back":{"url":"%s"%s},"front":{"url":"%s"%s}}}\n' \
        "$back_url" "$rb" "$front_url" "$rf"
}

# El proyecto pide Java 25 (servidor/pom.xml). Si el java por defecto es otro, usa el primer JDK 25 instalado.
usar_java_25() {
    local d
    java -version 2>&1 | grep -q 'version "25' && return
    for d in /usr/lib/jvm/*25* /opt/java/*25* "$HOME"/.sdkman/candidates/java/25*; do
        if "$d/bin/javac" -version 2>&1 | grep -q '^javac 25'; then
            export JAVA_HOME="$d" PATH="$d/bin:$PATH"
            return
        fi
    done
    echo "Hace falta un JDK 25 (lo pide servidor/pom.xml)" >&2
    exit 1
}

# Instala las dependencias del cliente si faltan o si package-lock.json ha cambiado. Desde cliente/.
dependencias_cliente() {
    [ -n "$(find node_modules/.package-lock.json -newer package-lock.json 2>/dev/null)" ] || npm ci
}
```

## `scripts/help.sh`

```bash
#!/usr/bin/env bash
# Explica el proyecto y las recetas (es lo que sale con `just` a secas).
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

cat <<'TXT'
Fichero .env (opcional, en la raíz; no se sube a git)
  BACK_PORT   Puerto del back.   Por defecto 8080.
  FRONT_PORT  Puerto del front.  Por defecto 4200.
Si no existe el .env, o falta una variable, se usa su valor por defecto.
La app lleva escritos 8080 y 4200 (la URL de la API en el cliente y el CORS del servidor): con otros puertos no funciona.
TXT
echo "Valores actuales: BACK_PORT=$back_port  FRONT_PORT=$front_port  (.env: $([ -f .env ] && echo existe || echo no existe))"
just --list
```

## `scripts/info.sh`

```bash
#!/usr/bin/env bash
# Los servicios, cómo conectarse a cada uno y si están arrancados, en JSON (formato del contrato, en servicios_json).
# Es la fuente de la verdad. Sale con 0 aunque algún servicio esté parado: eso lo dice `running`.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

up() { puerto_ocupado "$1" && echo true || echo false; }
servicios_json "$(up "$back_port")" "$(up "$front_port")"
```

## `scripts/build.sh`

```bash
#!/usr/bin/env bash
# Compila todos los servicios.
set -euo pipefail
# shellcheck source=scripts/lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

usar_java_25
(cd servidor && ./mvnw -q -DskipTests package)
(cd cliente && dependencias_cliente && npm run build)
```

## `scripts/start.sh`

```bash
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
```

## `scripts/stop.sh`

```bash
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
```

## `scripts/test-offline-fast.sh`

```bash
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
```

## `scripts/test-online-slow.sh`

```bash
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
```

## `cliente/playwright.config.ts`

```ts
import { defineConfig, devices } from '@playwright/test';

// La URL de la app la pone quien lanza Playwright (scripts/test-online-slow.sh): es la de front en "just info".
const baseURL = process.env['E2E_BASE_URL'];
if (!baseURL) {
  throw new Error('Falta E2E_BASE_URL: pon la URL de front que da "just info"');
}

const tamano = { width: 1280, height: 720 };

export default defineConfig({
  testDir: './e2e',
  // Los tests se ejecutan en secuencia: comparten una sola app y sus datos.
  fullyParallel: false,
  workers: 1,
  // Un reintento esconde un fallo.
  retries: 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL,
    trace: 'retain-on-failure',
    // Se graba siempre, con el cursor y el nombre de cada acción y 0,8 s por acción, para que se entienda al verlo.
    video: {
      mode: 'on',
      size: tamano,
      show: { actions: { duration: 800, position: 'top-right' } },
    },
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'], viewport: tamano } }],
});
```

## `cliente/e2e/seed.spec.ts`

```ts
import { test, expect } from './fixtures';
test('seed', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { level: 1, name: 'Aplicación educativa de lista de tareas' })).toBeVisible();
});
```

`cliente/e2e/fixtures.ts` es, sin cambios, el de `~/.claude/skills/k-test-e2e/references/preparar.md`.
