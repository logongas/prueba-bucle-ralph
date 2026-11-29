## 2026-11-29 · Planeando · spec.md

- Intentado: escribir spec.md (primer plan del issue) y dudas.md para D-01 (confirmación antes de borrar).
- Pasó: se creó la carpeta agents_plans/6-borrar-tarea/ con spec.md y dudas.md. Se investigó el código de TareasController, TareasService y AppComponent para seguir los patrones existentes (ResponseEntity, Optional, HttpClient). La duda sobre confirmación va a dudas.md con respuesta recomendada (no pedir). spec.md cubre ESC-01 a ESC-06.
- Probaría después: escribir tareas.md (segundo y último plan del issue) en la vuelta siguiente.

## 2026-11-29 · Planeando · tareas.md (nuevo)

- Intentado: escribir tareas.md a partir de spec.md (ESC-01 a ESC-06) y la exploración del código existente (TareasController, TareasService, AppComponent).
- Pasó: se creó tareas.md con dos tareas (TAREA-01: endpoint DELETE en servidor; TAREA-02: botón de borrar en cliente). Se creó progreso.md con ambas tareas en [ ]. D-01 resuelta: sin confirmación. planes-desfasados.sh da 0.
- Probaría después: nada; los planes del issue están completos.

## 2026-11-29 · Implementando · TAREA-01 · Endpoint DELETE /tareas/{id} en el servidor

- Intentado: añadir `borrarTarea(Long id)` a TareasService.java y `@DeleteMapping("/{id}")` a TareasController.java.
- Pasó: se implementó `borrarTarea` siguiendo el patrón de `completarTarea` (stream + filter + findFirst + map que elimina con tareas.remove). El endpoint DELETE devuelve 204 si existe, 404 si no, siguiendo el patrón del PATCH. Se añadió ADR-09 a servidor/ADR.md. `cd servidor && ./mvnw -q compile` termina sin errores.
- Probaría después: TAREA-02 (botón de borrar en el cliente) y los tests de API (ESC-01 y ESC-02).

## 2026-11-29 · Creando tests · TareasBorrarApiTest · TAREA-01

- Intentado: escribir TareasBorrarApiTest.java (ESC-01, ESC-02, ESC-06) siguiendo el patrón de TareasCompletarApiTest.java.
- Pasó: se crearon dos tests (`deleteExistenteDevuelve204YTareaDesapareceDeGet` y `deleteIdInexistenteDevuelve404`). `./mvnw test -Dtest=TareasBorrarApiTest` → 2 pasan, 0 fallan. Se actualizó progreso.md sección Tests.
- Probaría después: pasar a Depurando (todos los tests de la suite completa).

## 2026-11-29 · Implementando · TAREA-02 · Botón de borrar en el cliente Angular

- Intentado: añadir `borrarTarea(tarea: Tarea)` a app.component.ts y botón de borrar en app.component.html.
- Pasó: se implementó `borrarTarea` con `HttpClient.delete` y `observe: 'response'` para leer el status code (204 → quitar del array local, otro → no hacer nada). El botón `<button (click)="borrarTarea(tarea)">Borrar</button>` se añadió en el `@for` de app.component.html, sin confirmación (D-01). node_modules no existía, se instalaron con `npm install`. `npm run build` termina sin errores; output en `cliente/dist/cliente`. Se actualizó `comun/producto.md` para incluir "borrar una tarea" en las capacidades.
- Probaría después: los tests de API para TAREA-01 (Creando tests, ESC-01 y ESC-02) y luego Depurando.

## 2026-11-29 · Depurando · nada que hacer

- Intentado: ejecutar la suite completa con `cd servidor && ./mvnw -q verify` y compilar el cliente con `cd cliente && npm run build`.
- Pasó: `./mvnw verify` → BUILD SUCCESS, 21 tests pasan, 0 fallan (TareasCompletarApiTest: 4, HealthApiTest: 1, ServidorApplicationTests: 1, TareasApiTest: 2, TareasBorrarApiTest: 2, TareasServiceTest: 4, ListarTareasApiTest: 4, TareasValidacionApiTest: 3). `npm run build` → Application bundle generation complete. No hay nada que arreglar.
- Probaría después: nada; todo en verde.
