## 2026-11-30 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan del issue, con una tarea para el `<h1>` y su test en el cliente.
- Pasó: plan escrito, sin dudas; creado `progreso.md` con TAREA-01 en `[ ]`. No se ha compilado ni probado nada.
- Probaría después: nada; sigue Implementando.

## 2026-11-30 · Implementando · TAREA-01
- Intentado: añadir `<h1>Lista de tareas</h1>` como primera línea de `cliente/src/app/app.component.html`.
- Pasó: hecho; `cd cliente && npm run build` compila. Wiki sin cambios (el plan no pide documentación). Tests sin tocar (son de Creando tests).
- Probaría después: nada; sigue Creando tests.

## 2026-11-30 09:55 · Creando tests · app.component.spec.ts · TAREA-01
- Intentado: añadir al final de `cliente/src/app/app.component.spec.ts` un `describe` «AppComponent · Issue 14 · TAREA-01» con cuatro tests en caja negra sobre el DOM renderizado: el primer elemento es un `<h1>`, su texto es exactamente «Lista de tareas», solo hay un `<h1>`, y el elemento que le sigue es un `<p>` (el estado del servidor). Mismo montaje que los bloques anteriores (TestBed + `provideHttpClientTesting`, los GET iniciales se responden con `[]`).
- Pasó: `npx tsc -p tsconfig.spec.json --noEmit` pasa y Karma genera el bundle sin errores. No se han podido ejecutar: no hay Chrome en el sandbox (`No binary for ChromeHeadless`). `sudo apt-get install chromium` instala solo un stub que pide `snap install chromium`, y snap no funciona en el contenedor. Fallo de entorno para la ejecución.
- Probaría después: Depurando necesita un Chrome real: por ejemplo `npx puppeteer browsers install chrome` (descarga, hace falta red) y `CHROME_BIN` apuntando a él, o `google-chrome-stable` del repositorio de Google. La orden sería `cd cliente && CHROME_BIN=<ruta> npx ng test --watch=false --browsers=ChromeHeadless --include src/app/app.component.spec.ts`. Convendría apuntar en `agents_wiki/comun/desarrollo.md` cómo se pasan los tests del cliente (hoy solo dice cómo compilarlo y arrancarlo).

## 2026-11-30 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests del servidor y del cliente, con ChromeHeadless (`CHROME_BIN=/usr/bin/google-chrome-stable`).
- Pasó: todo pasa. Servidor: compila y 22 tests, 0 fallan. Cliente: `npm install` (faltaba `node_modules`), `npm run build` compila, `ng test` 29 de 29 SUCCESS, incluidos los 4 de TAREA-01. No se ha tocado código ni tests.
- Probaría después: nada; el issue puede darse por terminado.
