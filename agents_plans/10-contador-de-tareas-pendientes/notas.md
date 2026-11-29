## 2026-11-29 · Planeando · spec.md (C-01)
- Intentado: aplicar C-01: reescribir ESC-03 con el formato «N/M tareas» elegido por la persona en D-01, y cambiar «Dudas» a «Ninguna».
- Pasó: ESC-03 actualizado; sección Dudas queda «Ninguna»; C-01 marcado [x] en cambios-plan.md. desfasados: 0.
- Probaría después: escribir tareas.md.

## 2026-11-29 · Planeando · spec.md (nuevo)
- Intentado: leer el issue, la wiki (producto, glosario, desarrollo, ADR del servidor) y el código del cliente (app.component.ts, app.component.html).
- Pasó: la duda del formato (D-01) fue directamente a dudas.md porque el issue dice que la decide la persona. El resto del comportamiento (posición, visibilidad, actualización en tiempo real, singular/plural) quedó definido en ESC-01 a ESC-06. Se detectó que anadirTarea() no actualiza el array local, necesario para ESC-04.
- Probaría después: una vez resuelta D-01, escribir tareas.md con los pasos de implementación.

## 2026-11-29 · Planeando · tareas.md (nuevo)
- Intentado: leer spec.md (ESC-01 a ESC-06) y el código del cliente (app.component.ts, app.component.html) para escribir tareas.md. Revisado que anadirTarea() no actualiza this.tareas.
- Pasó: tareas.md escrito con dos tareas: TAREA-01 corrige anadirTarea() para empujar la tarea creada al array local; TAREA-02 añade el getter tareasPendientes y el texto del contador en la plantilla. progreso.md creado con las dos tareas en [ ]. desfasados: 0.
- Probaría después: pasar a Implementando.

## 2026-11-29 · Implementando · TAREA-02
- Intentado: añadir getter `tareasPendientes` en `app.component.ts` y `<p>{{ tareasPendientes }}/{{ tareas.length }} tareas</p>` en el bloque `@else` de `app.component.html`, justo antes de `<ul>`.
- Pasó: ambos cambios aplicados. `cd cliente && npm run build` → BUILD SUCCESS.
- Probaría después: pasar a Creando tests.

## 2026-11-29 · Creando tests · AppComponent · TAREA-01
- Intentado: escribir `app.component.spec.ts` con 4 tests unitarios de `anadirTarea()` para TAREA-01 (ESC-04). Sin Chrome instalado → instalado `google-chrome-stable` desde `dl.google.com`.
- Pasó: 4 tests pasan — `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 4 SUCCESS. `progreso.md` actualizado con la clase.
- Probaría después: tests de TAREA-02 (getter `tareasPendientes`, ESC-01 a ESC-06) y luego Depurando.

## 2026-11-29 · Creando tests · AppComponent · TAREA-02
- Intentado: añadir 9 tests unitarios de TAREA-02 (getter `tareasPendientes` y contador «N/M tareas» en la plantilla, ESC-01 a ESC-06) en `app.component.spec.ts`.
- Pasó: 9 tests nuevos + 4 existentes → TOTAL: 13 SUCCESS. Para los tests de plantilla (ESC-01, ESC-02, ESC-03), se llama a `fixture.detectChanges()` y se usa `httpMock.match(req => req.method === 'GET')` para agotar cualquier llamada GET de `ngOnInit` sin fallar si no hay ninguna.
- Probaría después: pasar a Depurando.

## 2026-11-29 · Implementando · TAREA-01
- Intentado: corregir el callback `next` de `anadirTarea()` en `cliente/src/app/app.component.ts` para que empuje la tarea creada al array `this.tareas`.
- Pasó: cambio aplicado (`next: (tareaCreada) => { this.tareas.push(tareaCreada); ... }`). `cd cliente && npm run build` → BUILD SUCCESS.
- Probaría después: TAREA-02 (getter `tareasPendientes` y contador en la plantilla).

## 2026-11-29 · Depurando · nada que hacer
- Intentado: compilar el cliente y ejecutar todos los tests para confirmar que todo está en verde después de los commits de Creando tests.
- Pasó: `cd cliente && npm run build` → BUILD SUCCESS. `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 13 SUCCESS, 0 fallan.
- Probaría después: nada, todo pasa.

## 2026-11-29 · Depurando · nada que hacer (tras ESC-05 y ESC-06 con httpMock)
- Intentado: compilar el cliente y ejecutar todos los tests después del commit 6350934 (reescritura de ESC-05 y ESC-06 con httpMock).
- Pasó: `cd cliente && npm run build` → BUILD SUCCESS. `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 14 SUCCESS, 0 fallan.
- Probaría después: nada, todo pasa.

## 2026-11-29 · Creando tests · AppComponent · TAREA-02 (ESC-05 y ESC-06 con httpMock)
- Intentado: reescribir los tests ESC-05 (líneas 132-139) y ESC-06 (líneas 142-159) de `app.component.spec.ts` para que llamen a `cambiarCompletada()` (PATCH con 200 y `actualizada.completada`) y a `borrarTarea()` (DELETE con 204) vía `httpMock`, en lugar de mutar `component.tareas` directamente.
- Pasó: 3 tests reemplazados por 4 (ESC-05 completa/descompleta, ESC-06 borra pendiente/borra completada). `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless` → TOTAL: 14 SUCCESS, 0 fallan.
- Probaría después: añadir el test de plantilla de ESC-04 (`anadirTarea()` con 201 y el texto «N/M tareas» en el DOM), y luego Depurando.
