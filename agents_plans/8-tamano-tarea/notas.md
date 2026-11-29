## 2026-11-29 · Planeando · tareas.md (nuevo)

- Intentado: escribir tareas.md como único plan del issue. Se leyó NuevaTareaRequest.java (max = 200), TareasValidacionApiTest.java (test con 201 chars) y ADR-07 de la wiki. D-01 de dudas.md estaba resuelta con todos los datos necesarios.
- Pasó: tareas.md y progreso.md creados sin dudas abiertas.
- Probaría después: nada, el plan está completo.

## 2026-11-29 · Implementando · TAREA-01

- Intentado: en `servidor/src/main/java/com/example/servidor/NuevaTareaRequest.java` cambiar `@Size(max = 200, ...)` por `@Size(max = 255, message = "El texto no puede tener más de 255 caracteres")`. Compilar con `cd servidor && ./mvnw -q compile`.
- Pasó: cambio hecho, compila (exit 0, BUILD SUCCESS). TAREA-01 marcada [x] en progreso.md.
- Probaría después: TAREA-02 (actualizar ADR-07 en `agents_wiki/servidor/ADR.md`) y los tests de la API (los escribe/ajusta Creando tests; TareasValidacionApiTest tiene `texto201CaracteresDa400ConProblemDetail` con 201 chars, que con el nuevo límite 255 ya no da 400).

## 2026-11-29 · Implementando · TAREA-02

- Intentado: en `agents_wiki/servidor/ADR.md`, ADR-07: título a «límite de 255 caracteres», Decisión con `@Size(max = 255, message = "El texto no puede tener más de 255 caracteres")`, Consecuencias con el mensaje «El texto no puede tener más de 255 caracteres». También el Contexto («de más de 200 caracteres» → 255) para que la página no quede con un valor que contradice al código. Compilar con `cd servidor && ./mvnw -q compile`.
- Pasó: ADR-07 actualizado (no hay ADR nuevo: ya existía, solo se reescribió, Decisiones del plan = Ninguna). Compila (exit 0, BUILD SUCCESS). TAREA-02 marcada [x]. La `description` del frontmatter y el `index.md` no citan el límite, así que no cambian.
- Probaría después: quedan los tests de la API de TAREA-01 (los escribe/ajusta Creando tests): `TareasValidacionApiTest.texto201CaracteresDa400ConProblemDetail` usa 201 chars, que con el nuevo límite 255 ya no da 400.

## 2026-11-29 · Creando tests · TareasValidacionApiTest · TAREA-01

- Intentado: ajustar `TareasValidacionApiTest` (API) al límite de 255. Se leyó spec/contrato por la wiki (ADR-04 Problem Details con `detail`, ADR-05 POST /tareas → 201 Created con body, ADR-06 campo `texto` en castellano, ADR-07 límite 255 y mensaje) y solo las firmas públicas de `NuevaTareaRequest` (`@Size(max = 255, message = "El texto no puede tener más de 255 caracteres")`). Se sustituyó el test `texto201CaracteresDa400ConProblemDetail` (201 chars, que con 255 ya no da 400) por dos: `texto255CaracteresSeAcepta` (255 → 201 Created, body con `texto` de 255 chars) y `texto256CaracteresDa400ConProblemDetail` (256 → 400, `detail` = «El texto no puede tener más de 255 caracteres»). Ejecutado con `cd servidor && ./mvnw test -Dtest=TareasValidacionApiTest`.
- Pasó: BUILD SUCCESS, 4 tests, 0 fallos, 0 errores. Apuntada la clase en progreso.md (sección Tests, TAREA-01 · API).
- Probaría después: nada; TAREA-01 ya tiene sus tests de API. TAREA-02 es Tests: no.

## 2026-11-29 · Depurando · nada que hacer

- Intentado: ejecutar toda la suite del servidor con `cd servidor && ./mvnw test` (ningún informe la había pasado entera tras los commits 4e15501 y e061c79).
- Pasó: BUILD SUCCESS, `Tests run: 22, Failures: 0, Errors: 0, Skipped: 0`. Todo compila (código y tests) y pasan todos los unitarios y de API. No se tocó nada.
- Probaría después: nada; la suite está en verde tras el último commit que toca código/tests.
