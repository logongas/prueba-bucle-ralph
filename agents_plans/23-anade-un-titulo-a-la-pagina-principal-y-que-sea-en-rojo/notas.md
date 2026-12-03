# Notas

## 2026-12-03 14:15 · Planeando · tareas.md
- Intentado: escribir `tareas.md`, el único plan marcado en el issue. Investigué el cliente (`shared/common/inicio/`, su spec y `app.routes.spec.ts`) y la wiki del cliente. Pasé las dudas a `do-factory-decidir` en modo diseño.
- Pasó: el clasificador dejó claro casi todo. La página principal es `Inicio` (ruta `/`); la lista `/tareas` ya tiene su `<h1>`. El título es un `<h1>` antes del enlace, con `h1 { color: red; }` en un `inicio.scss` nuevo enlazado con `styleUrl`. Se descartaron un hex, `--mat-sys-error` y el estilo en línea. El test viejo de Inicio no lo cambia ninguna tarea: los dos casos de `inicio.spec.ts` que exigen un único elemento y solo el texto del enlace caen con cualquier título, y los actualizará Creando tests o Depurando. Hay que avisarlo en el plan. `app.routes.spec.ts` solo mira los `<a>` y no se rompe. El texto del título no se pudo decidir: dos razonadores, dos refutadores y el juez (opus) dejaron en pie «Inicio» y «Lista de tareas», y no hay desempate. Va a `dudas.md` como D-01. `tareas.md` no se ha escrito.
- Probaría después: cuando D-01 esté resuelta, escribir `tareas.md` con una sola tarea (`<h1>` con el texto elegido + `inicio.scss` con `color: red` + `styleUrl` en `inicio.ts`, `Tests: unitarios`). En Contexto se avisa de los dos tests de `inicio.spec.ts` que caerán. No hay que volver a decidir lo que ya está aquí.

## 2026-12-03 15:45 · Planeando · tareas.md
- Intentado: escribir `tareas.md` con D-01 ya resuelta («Aplicación educativa de lista de tareas»), siguiendo lo decidido en la vuelta anterior.
- Pasó: `tareas.md` escrito con una sola tarea, TAREA-01 (`<h1>` antes del enlace en `inicio.html`, `inicio.scss` con `h1 { color: red; }`, `styleUrl` en `inicio.ts`, `Tests: unitarios`). El Contexto avisa de los dos tests de `inicio.spec.ts` que caerán («único elemento» y «no hay más texto»). Creado `progreso.md` con TAREA-01 en `[ ]`. No hizo falta volver a `do-factory-decidir`.
- Probaría después: Implementando, TAREA-01. Después, Creando tests debe actualizar `inicio.spec.ts` (los dos casos que caen) además de comprobar el título.

## 2026-12-03 16:45 · Implementando · TAREA-01
- Intentado: TAREA-01 tal como dice `tareas.md`: `<h1>Aplicación educativa de lista de tareas</h1>` antes del enlace en `inicio.html`, `inicio.scss` nuevo con `h1 { color: red; }` y `styleUrl: './inicio.scss'` en `inicio.ts`.
- Pasó: `cd cliente && npm run build` compila sin errores ni avisos. `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless` → 69 pasan, 2 fallan: justo los dos de `inicio.spec.ts` que el plan avisa que caen («tiene un único elemento y es un enlace <a>» y «no hay más texto en la página que el del enlace»). No se han tocado. La wiki no cambia (el plan no pide documentación y no hay decisiones nuevas).
- Probaría después: Creando tests, TAREA-01: actualizar esos dos casos de `inicio.spec.ts` y comprobar el `<h1>` (texto exacto, antes del enlace, color `rgb(255, 0, 0)`).

## 2026-12-03 15:46 · Creando tests · inicio.spec.ts
- Intentado: reescribir `cliente/src/app/shared/common/inicio/inicio.spec.ts` para TAREA-01 según `tareas.md`, sin leer el cuerpo del componente (solo su `@Component`). Seis casos: `<h1>` único con el texto exacto «Aplicación educativa de lista de tareas»; el `<h1>` va antes del enlace (`compareDocumentPosition`); color calculado del `<h1>` `rgb(255, 0, 0)`; el enlace dice «Lista de tareas»; el enlace apunta a `/tareas`; los únicos elementos son `H1` y `A`, en ese orden. Sustituyen a los dos casos viejos que fallaban («único elemento» y «no hay más texto»).
- Pasó: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless --include=src/app/shared/common/inicio/inicio.spec.ts` → 6 pasan, 0 fallan. Apuntada en `progreso.md`, sección «Tests».
- Probaría después: Depurando, pasar la suite entera del cliente (deberían caer 0) y la verificación completa.

## 2026-12-03 15:48 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests tras 6a2eb5a (que solo había ejecutado `inicio.spec.ts`): `cd servidor && ./mvnw verify`, `cd cliente && npm run build` y `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`.
- Pasó: servidor BUILD SUCCESS, 30 tests, 0 fallos, 0 errores. Cliente: el build compila sin errores; Karma, 73 SUCCESS, 0 fallan. No se ha tocado nada.
- Probaría después: nada de Depurando; el issue está listo para revisión.
