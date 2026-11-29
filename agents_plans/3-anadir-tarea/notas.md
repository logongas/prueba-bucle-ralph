## 2026-11-29 · Planeando · spec.md (nuevo)

- Intentado: crear spec.md con los criterios de aceptación de POST /tareas, el formulario del cliente y los tests de API.
- Pasó: spec.md escrito. Cinco criterios (ESC-01 a ESC-05). Decisiones documentadas: 201 Created, nombres en castellano, almacenamiento en memoria.
- Probaría después: diseno.md (contrato de la API: rutas, cuerpos, códigos) y tareas.md (pasos de implementación).

## 2026-11-29 · Planeando · diseno.md (nuevo)

- Intentado: escribir diseno.md con el contrato de POST /tareas, el modelo Tarea, las clases nuevas del servidor (Tarea, NuevaTareaRequest, TareasService, TareasController) y los cambios en el cliente Angular.
- Pasó: diseno.md escrito. Cuatro decisiones: @CrossOrigin en el controlador, AtomicLong para IDs, Tarea sin separar en DTO/entidad, FormsModule con [(ngModel)]. dudas.md creado con D-01 (texto vacío o muy largo), que el issue pide preguntar y spec.md dejó como fuera de alcance.
- Probaría después: tareas.md (pasos pequeños de implementación).

## 2026-11-29 · Planeando · spec.md (C-01), diseno.md (C-02), tareas.md (nuevo)

- Intentado: aplicar C-01 (spec.md: ESC-06 a ESC-09 de validación 400 con Problem Details), C-02 (diseno.md: respuesta 400, ValidacionAdvice, @NotBlank/@Size en NuevaTareaRequest, @Valid en TareasController, cambios del cliente), repasar diseno.md contra spec.md actualizado y escribir tareas.md.
- Pasó: spec.md actualizado con 4 criterios nuevos y la decisión de 400 vs 422; diseno.md actualizado con sección de dependencias, 400 en el contrato, ValidacionAdvice en las clases, flujos de error y decisiones de validación; tareas.md creado con TAREA-01 a TAREA-04; progreso.md creado. planes-desfasados.sh da desfasados: 0.
- Probaría después: implementación de TAREA-01 (pom.xml + Tarea + NuevaTareaRequest + TareasService).

## 2026-11-29 · Implementando · TAREA-01

- Intentado: añadir `spring-boot-starter-validation` al pom.xml y crear Tarea, NuevaTareaRequest y TareasService.
- Pasó: tres clases creadas en `com.example.servidor`. La compilación `./mvnw -q compile` terminó sin errores. Glosario actualizado con los campos de Tarea.
- Probaría después: TAREA-02 (TareasController con POST /tareas).

## 2026-11-29 · Implementando · TAREA-02

- Intentado: crear TareasController con @RestController, @CrossOrigin a http://localhost:4200, inyección de TareasService por constructor y método POST /tareas con @Valid @RequestBody NuevaTareaRequest que devuelve 201 con la Tarea.
- Pasó: TareasController.java creado. La compilación `cd servidor && ./mvnw -q compile` terminó sin errores. El glosario ya tenía la entrada «tarea» de TAREA-01; wiki sin más cambios (las ADR de CORS y AtomicLong van en TAREA-03).
- Probaría después: TAREA-03 (ValidacionAdvice para 400 con Problem Details).

## 2026-11-29 · Implementando · TAREA-04

- Intentado: añadir FormsModule a imports de AppComponent, propiedades textoNuevaTarea y mensajeError, método anadirTarea() con subscribe next/error; actualizar app.component.html con input [(ngModel)], div de error y botón Añadir.
- Pasó: cambios aplicados. `npm install` fue necesario (no había node_modules). La compilación `cd cliente && npm run build` terminó con «Application bundle generation complete». Wiki actualizada con el comando de compilación del cliente.
- Probaría después: tests de API (TAREA-02 y TAREA-03 los tienen pendientes).

## 2026-11-29 · Implementando · TAREA-03

- Intentado: crear ValidacionAdvice (@RestControllerAdvice que extiende ResponseEntityExceptionHandler, redefine handleMethodArgumentNotValid para devolver ProblemDetail 400 con Content-Type: application/problem+json), y añadir en ADR.md las decisiones ADR-02 (CORS), ADR-03 (AtomicLong) y ADR-04 (@RestControllerAdvice).
- Pasó: ValidacionAdvice.java creado. La compilación `cd servidor && ./mvnw -q compile` terminó sin errores. ADR.md actualizado con ADR-02, ADR-03 y ADR-04.
- Probaría después: TAREA-04 (cliente Angular: formulario con [(ngModel)], FormsModule, método anadirTarea con manejo de error 400).

## 2026-11-29 · Creando tests · TareasApiTest · TAREA-02

- Intentado: escribir TareasApiTest con dos métodos: postTareasDevuelve201ConIdTextoYCompletadaFalse (ESC-01, ESC-05) y postTareasDosLlamadasDevuelvenIdDistinto (ESC-02). @SpringBootTest(RANDOM_PORT) + TestRestTemplate, caja negra, sin asumir id=1 concreto.
- Pasó: `./mvnw test -Dtest=TareasApiTest` → 2 tests, 0 fallos, BUILD SUCCESS.
- Probaría después: TareasValidacionApiTest (TAREA-03: texto vacío, solo espacios, >200 chars → 400 con application/problem+json y detail en castellano).

## 2026-11-29 · Creando tests · TareasValidacionApiTest · TAREA-03

- Intentado: escribir TareasValidacionApiTest con tres métodos: textoVacioDa400ConProblemDetail (ESC-06, ESC-09), textoSoloEspaciosDa400ConProblemDetail (ESC-06, ESC-09) y texto201CaracteresDa400ConProblemDetail (ESC-07, ESC-09). Misma configuración que TareasApiTest: @SpringBootTest(RANDOM_PORT) + TestRestTemplate. Verificaciones: status 400, Content-Type contiene application/problem+json, detail no nulo.
- Pasó: `./mvnw test -Dtest=TareasValidacionApiTest` → 3 tests, 0 fallos, BUILD SUCCESS.
- Probaría después: nada en Creando tests — todas las clases pedidas están en progreso.md.

## 2026-11-29 · Depurando · nada que hacer

- Intentado: ejecutar `cd servidor && ./mvnw verify` y `cd cliente && npm ci && npm run build` para verificar que todo compila y los tests pasan.
- Pasó: servidor BUILD SUCCESS, 7 tests pasan (1 HealthApiTest, 2 TareasApiTest, 3 TareasValidacionApiTest, 1 ServidorApplicationTests), 0 fallan. Cliente: Application bundle generation complete.
- Probaría después: nada — todo en verde.

## 2026-11-29 · Implementando · wiki incompleta

- Intentado: añadir a `agents_wiki/servidor/ADR.md` las tres decisiones que `spec.md` prometía (ADR-05: 201 Created; ADR-06: campos en castellano; ADR-07: 400 no 422, límite 200 caracteres) y alinear la frase de `agents_wiki/index.md` con el `description` actualizado de `servidor/ADR.md`.
- Pasó: ADR-05, ADR-06 y ADR-07 añadidos. `description` del ADR actualizado. Línea de `index.md` alineada. Compilación `cd servidor && ./mvnw -q compile` → BUILD SUCCESS.
- Probaría después: nada — wiki completa y el servidor compila.
