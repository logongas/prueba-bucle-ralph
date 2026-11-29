## 2026-11-28 · Planeando · tareas.md

- Intentado: escribir tareas.md con 6 tareas (TAREA-01 a TAREA-06) que cubren ESC-01 a ESC-07, y crear progreso.md con todas en [ ].
- Pasó: tareas.md y progreso.md creados. No surgieron dudas; las decisiones de diseño ya estaban en spec.md.
- Probaría después: pasar a la fase de implementación con TAREA-01.

## 2026-11-28 · Planeando · spec.md

- Intentado: escribir spec.md con 7 criterios de aceptación (ESC-01 a ESC-07) para el esqueleto de la aplicación.
- Pasó: spec.md creado. No surgieron dudas que necesitaran do-factory-decidir; la única decisión de diseño (endpoint propio vs. Spring Boot Actuator) se resolvió directamente y se documentó en Decisiones.
- Probaría después: escribir tareas.md en la vuelta siguiente.

## 2026-11-28 · Planeando · tareas.md (C-01, sin informe) — vuelta aab4880

- Intentado: aplicar C-01 (quitar la tarea de escribir tests de API y mover Tests: API a TAREA-02).
- Pasó: C-01 aplicado y marcado [x] en cambios-plan.md; tareas.md y progreso.md actualizados. La vuelta terminó sin commit de informe en el issue (el commit lleva «[Planeando] sin informe»).
- Probaría después: (esta vuelta no tuvo seguimiento; la siguiente la recuperó como repaso).

## 2026-11-28 · Planeando · tareas.md (desfasado — typo en Documentación)

- Intentado: corregir en tareas.md «Documentación» que decía «se crea en TAREA-06» en lugar de «TAREA-05», y dejar constancia de la vuelta aab4880 sin informe.
- Pasó: corregido el typo. No había cambios pendientes en cambios-plan.md ni desfases en spec.md (revisado-contra ya era el SHA vigente). La vuelta aab4880 había renumerado las tareas al aplicar C-01 (TAREA-04→TAREA-03, etc.), lo que va contra la regla «al quitar una tarea no se renumeran las demás»; se deja constancia aquí pero el motivo dice «no cambiar nada más», por lo que no se deshace la renumeración en este repaso.
- Probaría después: pasar a la fase de implementación con TAREA-01.

## 2026-11-28 · Implementando · TAREA-01

- Intentado: crear `servidor/` con Spring Boot 3.4.5 (Java 25, Maven wrapper 3.9.9). start.spring.io bloqueado por firewall; se creó el proyecto manualmente y el wrapper con `mvn wrapper:wrapper` (Maven 3.9.12 disponible vía apt). Maven Central (repo.maven.apache.org) accesible.
- Pasó: `cd servidor && ./mvnw -q compile` termina con exit 0 (BUILD SUCCESS). Los warnings son de Java 25 sobre APIs internas de Maven/jansi, no del proyecto. No fue necesario `do-factory-decidir`.
- Probaría después: TAREA-02 (endpoint GET /health con test de API).

## 2026-11-29 · Implementando · TAREA-03

- Intentado: crear `cliente/` con un proyecto Angular 19.2.14. start.spring.io no relevante; se usó `npx @angular/cli@19.2.14 new cliente --style=css --routing=false --skip-git --skip-install`. Node 22.22.1 disponible; Angular 22 requería 22.22.3+, Angular 19 es compatible con >=22.0.0.
- Pasó: proyecto creado y dependencias instaladas con `npm install`. `npm run build` termina correctamente: `Application bundle generation complete`. `npm start` usa `ng serve` de `node_modules/.bin/ng` sin Angular CLI global. Sin decisiones que llevar a la wiki (la página de desarrollo es TAREA-05).
- Probaría después: TAREA-04 (pantalla que llama a GET /health, más CORS en el servidor).

## 2026-11-29 · Implementando · TAREA-02

- Intentado: crear `HealthController.java` en `servidor/src/main/java/com/example/servidor/` con `@RestController` que atiende `GET /health` y devuelve `Map.of("status", "ok")` (HTTP 200, cuerpo JSON `{"status":"ok"}`). Sin Actuator. Crear `agents_wiki/servidor/ADR.md` con la decisión ADR-01.
- Pasó: `cd servidor && ./mvnw -q compile` termina con exit 0 (BUILD SUCCESS). Los warnings son de Java 25 sobre APIs internas, no del proyecto. La decisión spec.md «Endpoint propio en lugar de Spring Boot Actuator» pasada a agents_wiki/servidor/ADR.md como ADR-01.
- Probaría después: TAREA-03 (proyecto Angular).

## 2026-11-29 · Implementando · TAREA-05

- Intentado: crear `agents_wiki/comun/desarrollo.md` con `type: tecnico` y las cuatro órdenes exactas (compilar, tests, arrancar servidor, arrancar cliente). Actualizar `agents_wiki/index.md` con la nueva página.
- Pasó: fichero creado. `cd servidor && ./mvnw -q compile` → BUILD SUCCESS (exit 0). No surgieron decisiones candidatas a ADR (tareas.md: «Ninguna propia de este plan»).
- Probaría después: todas las tareas del plan están [x]; la fase de implementación ha terminado.

## 2026-11-29 · Implementando · TAREA-04

- Intentado: añadir `@CrossOrigin(origins = "http://localhost:4200")` en `HealthController.java`; modificar `AppComponent` para llamar a `GET http://localhost:8080/health` con `HttpClient` al arrancar (`ngOnInit`) y mostrar la respuesta en `app.component.html`; añadir `provideHttpClient()` en `app.config.ts`; reemplazar la plantilla por defecto de Angular con `<p>{{ estadoServidor }}</p>`.
- Pasó: servidor compila (`cd servidor && ./mvnw -q compile` → exit 0). Cliente compila (`cd cliente && npm run build` → `Application bundle generation complete`). Sin decisiones candidatas a ADR (tareas.md: «Ninguna propia de este plan»; spec.md sitúa CORS como requisito de implementación, no criterio independiente).
- Probaría después: TAREA-05 (crear `agents_wiki/comun/desarrollo.md`).

## 2026-11-29 · Creando tests · HealthApiTest · TAREA-02

- Intentado: escribir `HealthApiTest` en `servidor/src/test/java/com/example/servidor/` con `@SpringBootTest(webEnvironment = RANDOM_PORT)`, `TestRestTemplate` y `@LocalServerPort`; el test hace `GET /health` y comprueba HTTP 200 y `{"status":"ok"}` (ESC-03 y ESC-04). Apuntado en progreso.md sección «Tests».
- Pasó: `./mvnw test -Dtest=HealthApiTest` → BUILD SUCCESS, 1 test pasa, 0 fallan, 0 se saltan.
- Probaría después: pasar a Depurando para verificar que toda la suite sigue en verde.

## 2026-11-29 · Depurando · nada que hacer

- Intentado: ejecutar la suite completa con `cd servidor && ./mvnw test` y compilar el cliente con `cd cliente && npm run build`.
- Pasó: todo pasa. Servidor: 2 tests (ServidorApplicationTests + HealthApiTest), 0 fallan, 0 se saltan, BUILD SUCCESS. Cliente: `Application bundle generation complete`.
- Probaría después: pasar a do-factory-siguiente-fase para decidir la fase siguiente.

## 2026-11-29 · Depurando · cliente/src/app/app.component.spec.ts

- Intentado: borrar `cliente/src/app/app.component.spec.ts` (3 tests unitarios de Angular que el issue deja fuera de alcance) y añadir la sección `## Instalar dependencias del cliente` con `cd cliente && npm install` a `agents_wiki/comun/desarrollo.md` para ESC-05.
- Pasó: spec borrado, anotado en progreso.md «Tests borrados». Wiki actualizada. Servidor: `cd servidor && ./mvnw test` → 2 pasan, 0 fallan, BUILD SUCCESS. Cliente: `cd cliente && npm run build` → Application bundle generation complete.
- Probaría después: pasar a do-factory-siguiente-fase.
