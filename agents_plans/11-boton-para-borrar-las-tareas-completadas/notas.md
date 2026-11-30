## 2026-11-30 · Implementando · TAREA-01 · Getter `hayCompletadas` y método `borrarCompletadas()`
- Intentado: añadir el getter `hayCompletadas` y el método `borrarCompletadas()` en `cliente/src/app/app.component.ts`, justo después del getter `tareasPendientes`.
- Pasó: el código se añadió exactamente como lo especificaba `tareas.md`. Se instalaron dependencias con `npm install` (no estaban en el sandbox) y se compiló con `npm run build`. Compiló sin errores.
- Probaría después: implementar TAREA-02, el botón en la plantilla.

## 2026-11-30 · Implementando · TAREA-02 · Botón «Borrar completadas» en la plantilla
- Intentado: añadir en `cliente/src/app/app.component.html`, dentro del bloque `@else` y justo antes de la `<ul>`, el botón `<button (click)="borrarCompletadas()" [disabled]="!hayCompletadas">Borrar completadas</button>`.
- Pasó: el botón se añadió exactamente como lo especificaba `tareas.md`, usando comillas dobles como el resto de la plantilla. Se compiló con `cd cliente && npm run build` → Application bundle generation complete, sin errores. Con TAREA-01 y TAREA-02 hechas, todas las unidades de `progreso.md` quedan `[x]`.
- Probaría después: nada en Implementando; toca Creando tests (los tests unitarios de ambas tareas, `Tests: unitarios`).

## 2026-11-29 · Planeando · tareas.md (nuevo)
- Intentado: escribir tareas.md, el único plan que pide el issue.
- Pasó: se leyó el componente Angular existente (`app.component.ts`, `app.component.html`, `app.component.spec.ts`) y se comprobó que `borrarTarea()` ya gestiona `DELETE /tareas/{id}`. Se escribió el plan con dos tareas: la lógica TypeScript y el botón en la plantilla.
- Probaría después: implementar TAREA-01 y TAREA-02 directamente, son cambios pequeños y sin dependencias externas.

## 2026-11-30 · Creando tests · app.component.spec.ts · Issue 11 · TAREA-01 · hayCompletadas y borrarCompletadas()
- Intentado: escribir la clase de tests unitarios de TAREA-01 (getter `hayCompletadas` y método `borrarCompletadas()`), añadiendo un `describe` nuevo a `cliente/src/app/app.component.spec.ts` con el mismo montaje que el resto (TestBed + `provideHttpClient()` + `provideHttpClientTesting()` + `HttpTestingController`). 7 tests: 4 de `hayCompletadas` (vacío, con pendientes sin completar, con una completada, con todas completadas) y 3 de `borrarCompletadas()` (mezcla → un DELETE `/tareas/{id}` por completada y quedan solo las pendientes; sin completadas → ninguna petición; todas completadas → array vacío tras los 204).
- Pasó: faltaba el navegador para Karma (en Ubuntu «resolute» `chromium` es solo envoltorio de snap y la descarga de Puppeteer la bloquea el firewall con 403). Se instaló Google Chrome stable real desde `https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb` (HTTP 200). `cd cliente && CHROME_BIN=/usr/bin/google-chrome-stable npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 21 SUCCESS, 0 fallan (14 previas + 7 nuevas). Se persistió `CHROME_BIN` en `/etc/sandbox-persistent.sh`.
- Probaría después: nada en Creando tests para este issue (TAREA-02 pide `Tests: unitarios`, pero es el botón en la plantilla; sus comprobaciones de presencia/estado del botón son la siguiente clase). Queda TAREA-02.

## 2026-11-30 · Creando tests · app.component.spec.ts · Issue 11 · TAREA-02 · botón «Borrar completadas»
- Intentado: escribir la clase de tests unitarios de TAREA-02 (el botón «Borrar completadas» en `app.component.html`), añadiendo un `describe` nuevo a `cliente/src/app/app.component.spec.ts` con el mismo montaje que el resto (TestBed + `provideHttpClient()` + `provideHttpClientTesting()`). 4 tests en caja negra sobre el DOM renderizado: (1) el botón se renderiza cuando hay tareas; (2) está desactivado cuando hay tareas pero ninguna completada; (3) se activa cuando al menos una está completada; (4) al pulsarlo (activo) invoca `borrarCompletadas()` una vez (con `spyOn`). El botón se localiza por su texto, sin leer `app.component.html`; el GET inicial se responde con `httpMock.match`+`flush([])` como en los tests del contador.
- Pasó: `CHROME_BIN=/usr/bin/google-chrome-stable npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 25 SUCCESS, 0 fallan (21 previas + 4 nuevas). El navegador y las dependencias ya estaban instalados de la vuelta anterior.
- Probaría después: nada en Creando tests para este issue. Con TAREA-01 y TAREA-02 cubiertas, todas las unidades que piden tests (`Tests: unitarios`) los tienen apuntados en `progreso.md`.

## 2026-11-30 · Depurando · nada que hacer
- Intentado: ejecutar todo tras el último commit de tests (5c959dc). Servidor: `cd servidor && ./mvnw -q verify` → BUILD SUCCESS (8 clases, 22 tests, 0 fallos, 0 errores: TareasServiceTest, HealthApiTest, TareasValidacionApiTest, ServidorApplicationTests, ListarTareasApiTest, TareasApiTest, TareasBorrarApiTest, TareasCompletarApiTest). Cliente: `cd cliente && npm run build` → Application bundle generation complete, sin errores; `CHROME_BIN=/usr/bin/google-chrome-stable npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 25 SUCCESS, 0 fallan.
- Pasó: todo compila y todos los tests (unitarios del cliente y API/unitarios del servidor) pasan. No se tocó nada de código ni tests. El navegador Chrome y las dependencias ya estaban del `Creando tests`.
- Probaría después: nada; la fase queda terminada con todo en verde.
