---
type: tecnico
description: "Cómo se compila, se prueba y se arranca el proyecto con las recetas de just"
tags: []
---

# Desarrollo

El proyecto se compila, se prueba, se arranca y se para con `just <receta>`, desde la raíz del repositorio. Las recetas están en el `justfile` y el código de cada una en `scripts/`.

| Receta | Qué hace |
|--------|----------|
| `just setup` | Instala las dependencias del servidor y del cliente y el Chromium de Playwright. Se lanza al clonar el proyecto y cuando cambian las dependencias; se puede repetir |
| `just build` | Empaqueta el servidor sin pasar sus tests y hace el build de producción del cliente |
| `just start` | Arranca el servidor y el cliente en segundo plano y vuelve cuando los dos responden. Antes hay que haber lanzado `just build` |
| `just stop` | Para lo que arrancó `just start`, y nada más |
| `just info` | La URL de cada servicio y si está arrancado, en JSON |
| `just reset-database-develop` | No hace nada: la app no tiene base de datos. Lo dice y acaba bien |
| `just test-offline-fast` | Pasa a la vez los tests del servidor y los del cliente, sin necesidad de arrancar la app |
| `just test-online-slow` | Pasa los tests e2e contra la app arrancada y graba sus vídeos (ver [Tests e2e](#tests-e2e)) |

`test-offline-slow`, `test-offline-long-running`, `test-online-fast` y `test-online-long-running` no están implementadas: fallan.

## Java y Node

El servidor necesita un JDK 25 (`servidor/pom.xml`). Si el `java` por defecto es de otra versión, las recetas buscan un JDK 25 instalado (`usar_java_25`, en `scripts/lib/comun.sh`).

El cliente está en Angular 21 y necesita Node `^20.19`, `^22.12` o `>=24` (ADR-01 de [cliente/ADR.md](/cliente/ADR.md)). `just build` y `just test-offline-fast` instalan sus dependencias con `npm ci` si faltan o si `package-lock.json` ha cambiado. Las órdenes de `ng` sueltas se lanzan con el CLI del proyecto (`npx ng`).

`just build` necesita red: el build de producción del cliente descarga la hoja de Material Icons de `fonts.googleapis.com` para incrustarla en `index.html` (ADR-03 de [cliente/ADR.md](/cliente/ADR.md)).

Los tests del cliente usan Karma con Google Chrome sin ventana.

`just setup` no instala el JDK, Node ni Google Chrome: si falta alguno, falla y dice cuál.

## Tests e2e

Son de Playwright y están en `cliente/e2e/`, con la configuración en `cliente/playwright.config.ts`. En `cliente/e2e/tareas/` van juntos el guion de cada test (`test-NNN-<slug>.guion.md`) y su `.spec.ts`. Los `.spec.ts` importan `test` y `expect` de `cliente/e2e/fixtures.ts`, que hace fallar el test si hay un `console.error` o una respuesta 5xx que no espera. `cliente/e2e/seed.spec.ts` solo abre el inicio y comprueba que ha cargado.

El navegador lo instala `just setup`; si le faltan librerías del sistema y no puede instalarlas sin contraseña, falla y dice la orden que hay que lanzar. Con la app arrancada (`just start`), se lanzan con `just test-online-slow`, que le pasa a Playwright la URL del cliente en `E2E_BASE_URL`. Se ejecutan de uno en uno y sin reintentos.

El vídeo se graba siempre, con el cursor, el nombre de cada acción y 0,8 s por acción, para poder seguirlo al verlo. Quedan en `.run/videos/`, un `.webm` por test, solo los de la última ejecución.

Las ejecuciones de [agent-cloud](claude-en-github.md#tests-e2e-y-web) también los pasan, dejan sus vídeos y el informe de Playwright como artefacto y los publican en una web pública.

## Puertos

El servidor escucha en `http://localhost:8080` y el cliente en `http://localhost:4200`. Son fijos (ADR-04 de [ADR.md](ADR.md)): no se cambian con `BACK_PORT` ni `FRONT_PORT` en un `.env`. Si alguno está ocupado, `just start` falla con un aviso.

## Logs

En `.run/`, que no se sube a git: `back.log` y `front.log` al arrancar la app, y `test-servidor.log` y `test-cliente.log` al pasar los tests.
