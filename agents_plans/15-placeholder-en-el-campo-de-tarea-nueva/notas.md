## 2026-11-30 · Planeando · tareas.md
- Intentado: escribir `tareas.md` (el único plan del issue), con una tarea para el `placeholder` y su test unitario. Como el issue reserva el texto a la persona, la duda va directa a `dudas.md` (D-01) con opciones, sin pasar por `do-factory-decidir`.
- Pasó: `tareas.md`, `dudas.md` y `progreso.md` creados. TAREA-01 queda bloqueada por D-01.
- Probaría después: cuando D-01 esté resuelta, implementar TAREA-01 con el texto tal cual.

## 2026-11-30 · Planeando · tareas.md (C-01)
- Intentado: aplicar C-01: quitar el bloqueo de D-01 de TAREA-01, usar «Escribe una tarea nueva» en el `placeholder` y en el test, y dejar «Dudas» en «Ninguna».
- Pasó: `tareas.md` corregido en el sitio; C-01 marcado `[x]`. `progreso.md` ya tenía TAREA-01 en `[ ]`.
- Probaría después: Implementando TAREA-01 y luego Creando tests.

## 2026-11-30 · Implementando · TAREA-01
- Intentado: añadir `placeholder="Escribe una tarea nueva"` al `<input [(ngModel)]="textoNuevaTarea" />` (línea 3 de `app.component.html`), sin tocar checkbox ni botón.
- Pasó: hecho. `npm ci` y `cd cliente && npm run build` compilan sin errores. No hay cambios de wiki (el plan dice «Ninguna»).
- Probaría después: Creando tests (test unitario del placeholder) y Depurando.

## 2026-11-30 · Creando tests · app.component.spec.ts · TAREA-01
- Intentado: añadir al final de `cliente/src/app/app.component.spec.ts` un `describe` «AppComponent · Issue 15 · TAREA-01 · placeholder del campo de tarea nueva» con tres tests en caja negra sobre el DOM renderizado: hay un solo `<input>` que no es checkbox; ese `<input>` lleva `placeholder="Escribe una tarea nueva"`; y con tareas en la lista sigue siendo el único no checkbox con el placeholder (los dos checkbox no lo son). Montado igual que los `describe` anteriores (TestBed, `provideHttpClientTesting`, flush de los GET iniciales).
- Pasó: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless --include src/app/app.component.spec.ts` → 32 SUCCESS (los 3 nuevos incluidos). Apuntado en `progreso.md`, «Tests».
- Probaría después: Depurando solo tiene que confirmar que todo sigue en verde (`cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`); no queda ninguna clase de tests pendiente.

## 2026-11-30 10:22 · Depurando · nada que hacer
- Intentado: pasar toda la batería tras a2cea98 con las órdenes de la wiki (`comun/desarrollo.md`) y de `agents.config.js`: `cd servidor && ./mvnw -q verify`, `cd cliente && npm ci && npm run build` y `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`.
- Pasó: todo en verde. Servidor: BUILD SUCCESS, 22 tests, 0 fallos, 0 errores (sumados de `target/surefire-reports`). Cliente: `Application bundle generation complete` y `TOTAL: 32 SUCCESS` (los 3 de TAREA-01 incluidos). No se ha tocado código ni tests.
- Probaría después: nada; el issue está listo para la red de seguridad y la revisión.

## 2026-11-30 · Planeando · tareas.md (C-02)
- Intentado: aplicar C-02: añadir TAREA-02 (`aria-label="Escribe una tarea nueva"` en el `<input>` de tarea nueva, `Tests: unitarios`) y su línea `[ ]` en `progreso.md`.
- Pasó: `tareas.md` y `progreso.md` actualizados; C-02 marcado `[x]`. TAREA-01 no cambia.
- Probaría después: Implementando TAREA-02, luego Creando tests y Depurando.

## 2026-11-30 · Planeando · tareas.md (C-02, repaso)
- Intentado: C-02 llevaba «· Aplicado» pero seguía con `[ ]`; marcarlo `[x]` y comprobar que TAREA-02 en `tareas.md` y `progreso.md` cuadran con él.
- Pasó: C-02 marcado `[x]`. TAREA-02 (aria-label «Escribe una tarea nueva», con `Tests: unitarios`) y su línea `[ ]` en `progreso.md` cuadran; no hizo falta tocarlos. `planes-desfasados.sh`: desfasados: 0.
- Probaría después: Implementando TAREA-02, luego Creando tests y Depurando.

## 2026-11-30 · Implementando · TAREA-02
- Intentado: añadir `aria-label="Escribe una tarea nueva"` al `<input [(ngModel)]="textoNuevaTarea" placeholder="Escribe una tarea nueva" />` (línea 3 de `cliente/src/app/app.component.html`), sin tocar el `placeholder`, el checkbox ni el botón.
- Pasó: hecho. `cd cliente && npm run build` → Application bundle generation complete. Los tests existentes del cliente (`cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`) siguen en verde: 32 SUCCESS. TAREA-02 marcada `[x]` en `progreso.md`. Sin cambios de wiki (el plan dice «Ninguna») ni decisiones.
- Probaría después: Creando tests (test unitario del `aria-label` en `app.component.spec.ts`: el `<input>` no checkbox lo lleva y los checkbox no) y Depurando.

## 2026-11-30 · Creando tests · app.component.spec.ts · TAREA-02
- Intentado: añadir al final de `cliente/src/app/app.component.spec.ts` un `describe` «AppComponent · Issue 15 · TAREA-02 · aria-label del campo de tarea nueva» con tres tests en caja negra sobre el DOM renderizado: el único `<input>` no checkbox lleva `aria-label="Escribe una tarea nueva"`; su `aria-label` coincide con su `placeholder`; y con dos tareas en la lista los dos checkbox no llevan ese `aria-label` y solo hay un `<input>` con él, que no es checkbox. Montado igual que el `describe` de TAREA-01 (TestBed, `provideHttpClientTesting`, flush de los GET iniciales), sin leer el cuerpo del componente.
- Pasó: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless --include src/app/app.component.spec.ts` → TOTAL: 35 SUCCESS (los 3 nuevos incluidos). Apuntado en `progreso.md`, «Tests».
- Probaría después: Depurando solo tiene que confirmar que toda la batería sigue en verde (servidor con `cd servidor && ./mvnw -q verify`, cliente con `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`); no queda ninguna clase de tests pendiente.

## 2026-11-30 10:38 · Depurando · nada que hacer
- Intentado: pasar toda la batería tras 63f30aa (aria-label en `app.component.html`) y 06ddcbe (tests de TAREA-02) con las órdenes de la wiki (`comun/desarrollo.md`) y de `agents.config.js`: `cd servidor && ./mvnw -q verify`, `cd cliente && npm ci && npm run build` y `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`.
- Pasó: todo en verde. Servidor: rc 0 (BUILD SUCCESS), 22 tests, 0 fallos, 0 errores (sumados de `target/surefire-reports`). Cliente: `Application bundle generation complete` y `TOTAL: 35 SUCCESS` (los 3 de TAREA-01 y los 3 de TAREA-02 incluidos). No se ha tocado código ni tests.
- Probaría después: nada; el issue está listo para la red de seguridad y la revisión.
