---
type: decision
description: "Decisiones del servidor Spring Boot: endpoint de vida, CORS por controlador, IDs, códigos de respuesta de la API, campos en castellano, validación con 400 y Problem Details, y reglas de arquitectura con ArchUnit como tests JUnit normales sobre capas reconocidas por el estereotipo de Spring"
tags: []
---

# Decisiones del servidor

Cada decisión se explica con su **Contexto**, **Decisión**, **Alternativas descartadas** y **Consecuencias**. Si una decisión cambia, se reescribe aquí; este documento no es un histórico.

## ADR-01 · El endpoint de vida es un controlador REST propio, sin Spring Boot Actuator

**Contexto:** el servidor necesita un endpoint `GET /health` que confirme que está vivo. Spring Boot Actuator lo proporciona sin código extra, pero añade una dependencia y una capa de configuración (habilitación, seguridad, formatos de respuesta) que no hace falta en este esqueleto.

**Decisión:** usar un `@RestController` propio (`HealthController`) que atiende `GET /health` y devuelve HTTP 200 y `{"status":"ok","aplicacion":"lista-de-tareas","parte":"servidor","version":"1"}` (el estado, el nombre de la aplicación, la parte que responde en `parte` y la versión de la API en `version`). Sin Actuator.

**Alternativas descartadas:** Spring Boot Actuator (`/actuator/health`): introduce complejidad y dependencias que el esqueleto no necesita.

**Consecuencias:** `HealthController` y su test son los únicos artefactos del endpoint; nada que configurar más allá de la clase.

## ADR-02 · CORS con @CrossOrigin en el controlador, no configuración global

**Contexto:** el cliente Angular corre en `http://localhost:4200` y el servidor en `http://localhost:8080`. Sin CORS, el navegador bloqueará las peticiones. Hay dos sitios para configurarlo: anotación `@CrossOrigin` por controlador o un bean `WebMvcConfigurer` global.

**Decisión:** anotar cada controlador con `@CrossOrigin(origins = "http://localhost:4200")`, igual que `HealthController`.

**Alternativas descartadas:** configuración global (`WebMvcConfigurer`): añade un bean extra sin ventaja cuando solo hay dos controladores con la misma necesidad.

**Consecuencias:** cada controlador declara explícitamente su CORS. Si se añaden más controladores, se repite la anotación o se migra a configuración global en ese momento.

## ADR-03 · AtomicLong para el contador de IDs

**Contexto:** el ID de cada tarea debe ser único y crecer con cada creación. La lista está en un singleton de Spring; si dos peticiones llegan a la vez, `list.size() + 1` puede devolver el mismo valor.

**Decisión:** usar `AtomicLong.incrementAndGet()` como contador en `TareasService`.

**Alternativas descartadas:** `list.size() + 1`: no es seguro en concurrencia. `synchronized`: más código para el mismo resultado.

**Consecuencias:** el primer ID es 1 y cada llamada obtiene el siguiente valor sin colisiones.

## ADR-04 · @RestControllerAdvice que extiende ResponseEntityExceptionHandler para Problem Details

**Contexto:** con `spring-boot-starter-validation` y `@Valid`, Spring lanza `MethodArgumentNotValidException` cuando la validación falla. Hay varias formas de capturar ese error y devolver Problem Details con un `detail` en castellano.

**Decisión:** crear `ValidacionAdvice` anotado con `@RestControllerAdvice` que extiende `ResponseEntityExceptionHandler` y redefine `handleMethodArgumentNotValid` para extraer el primer mensaje de validación y ponerlo en el campo `detail` del `ProblemDetail`. La respuesta lleva `Content-Type: application/problem+json`.

**Alternativas descartadas:** `spring.mvc.problemdetails.enabled=true`: solo pone `detail: "Invalid request content."`, sin el mensaje en castellano. `@ExceptionHandler` sin extender `ResponseEntityExceptionHandler`: posible, pero prescinde de la infraestructura de Spring para construir la respuesta correctamente.

**Consecuencias:** el campo `detail` lleva el mensaje del constraint que falló (p. ej. «El texto no puede estar vacío»).

## ADR-05 · POST /tareas devuelve 201 Created, no 200

**Contexto:** `POST /tareas` crea un recurso nuevo. El código de respuesta señala si la operación ha creado un recurso (201) o solo ha procesado una petición (200).

**Decisión:** `TareasController` devuelve `ResponseEntity.status(HttpStatus.CREATED).body(tarea)`, que emite 201 Created.

**Alternativas descartadas:** 200 OK: semánticamente incorrecto para creación de recurso; lo esperarían los tests y el cliente si se eligiera, con el riesgo de enmascarar errores.

**Consecuencias:** `TareasController`, los tests de API y el cliente Angular esperan 201, no 200.

## ADR-06 · Campos del JSON de tarea en castellano, salvo `id`

**Contexto:** primera entidad del dominio. El vocabulario del dominio está en castellano; hay que decidir si los campos del JSON lo siguen o usan inglés.

**Decisión:** los campos `texto` y `completada` siguen el vocabulario del dominio en castellano. El campo `id` se mantiene en inglés por ser universal. El glosario, las clases Java, el cliente Angular y los tests usan los mismos nombres.

**Alternativas descartadas:** inglés puro (`text`, `completed`): distancia innecesaria con el dominio. Mezcla inconsistente: peor que cualquiera de los dos extremos.

**Consecuencias:** `Tarea.java`, `NuevaTareaRequest.java`, el cliente Angular y todos los tests usan `texto` y `completada`.

## ADR-07 · Validación del texto: 400 Bad Request, no 422; límite de 255 caracteres

**Contexto:** el servidor rechaza textos vacíos, de solo espacios o de más de 255 caracteres. Los dos códigos candidatos son 400 Bad Request y 422 Unprocessable Entity. La persona decidió 400 (D-01).

**Decisión:** `NuevaTareaRequest` lleva `@NotBlank(message = "El texto no puede estar vacío")` y `@Size(max = 255, message = "El texto no puede tener más de 255 caracteres")`; `@Valid` en el `@RequestBody` de `TareasController` activa la validación. Cuando falla, `ValidacionAdvice` (ADR-04) devuelve 400 con Problem Details y el `detail` en castellano.

**Alternativas descartadas:** 422 Unprocessable Entity: semánticamente más preciso para fallos de reglas de negocio, pero la persona eligió 400 en D-01.

**Consecuencias:** los tests y el cliente deben esperar 400, no 422. Los mensajes de error son «El texto no puede estar vacío» y «El texto no puede tener más de 255 caracteres».

## ADR-08 · PATCH /tareas/{id} devuelve 200 con la tarea actualizada, no 204

**Contexto:** `PATCH /tareas/{id}` modifica el campo `completada` de una tarea. El código de respuesta puede ser 204 No Content (sin cuerpo) o 200 OK con la tarea actualizada.

**Decisión:** devolver 200 con la tarea completa como cuerpo (`id`, `texto`, `completada`). Así el cliente confirma el estado guardado en el servidor sin necesidad de un `GET` adicional.

**Alternativas descartadas:** 204 No Content: semánticamente válido, pero obliga al cliente a mantener el estado por su cuenta sin confirmación del servidor.

**Consecuencias:** `TareasController`, los tests de API y el cliente Angular esperan 200 con cuerpo `Tarea` en la respuesta al `PATCH`. Si la tarea no existe, responde 404 con `ResponseEntity.notFound().build()`.

## ADR-09 · DELETE /tareas/{id} devuelve 204 sin cuerpo, no 200 con la tarea borrada

**Contexto:** `DELETE /tareas/{id}` elimina una tarea. Las alternativas son 204 No Content (sin cuerpo) o 200 OK con la tarea eliminada como cuerpo.

**Decisión:** devolver 204 sin cuerpo cuando la tarea existe y se borra. Si no existe, responder 404 sin cuerpo, igual que `PATCH /tareas/{id}` en el caso de no encontrado (ADR-08). El cliente ya tiene la tarea en memoria local y no necesita recibirla de vuelta.

**Alternativas descartadas:** 200 con la tarea borrada: añade un cuerpo que el cliente no necesita si ya tiene la tarea en memoria local.

**Consecuencias:** `TareasController`, los tests de API y el cliente Angular esperan 204 en la respuesta al `DELETE`. `borrarTarea` en `TareasService` devuelve `Optional<Tarea>`: vacío si no existía.

## ADR-10 · Las reglas de arquitectura son tests JUnit 5 normales con el núcleo de ArchUnit, no `archunit-junit5` con `@ArchTest`

**Contexto:** el servidor comprueba reglas de arquitectura con ArchUnit en `servidor/src/test/java/com/example/servidor/ArquitecturaTest.java`. ArchUnit ofrece dos formas de escribirlas: su motor de JUnit 5 (`archunit-junit5`, con `@AnalyzeClasses` y campos `@ArchTest`) o el núcleo (`archunit`) con un `ClassFileImporter` y métodos `@Test` corrientes que llaman a `regla.check(clases)`. Con el Surefire 3.5.3 y la JUnit Platform 1.11.4 que gestiona Spring Boot 3.4.5, la primera forma (probada con ArchUnit 1.4.1 y 1.5.1) ejecuta la clase con `Tests run: 0`: el build queda verde sin evaluar ninguna regla, incluso con una que debe fallar. La causa no se ha confirmado. La segunda forma ejecuta las reglas y falla cuando debe.

**Decisión:** la dependencia es `com.tngtech.archunit:archunit:1.5.1` con `scope` `test` y versión fija (Spring Boot no la gestiona). `ArquitecturaTest` es una clase JUnit 5 corriente, sin `@SpringBootTest` ni anotaciones de ArchUnit: un campo estático con las clases importadas de `com.example.servidor` con `ImportOption.Predefined.DO_NOT_INCLUDE_TESTS` (los tests están en el mismo paquete) y un método `@Test` por regla, con nombre en castellano, que llama a `.check(CLASES)`.

**Alternativas descartadas:** `archunit-junit5` con `@ArchTest`: un test que no se ejecuta y queda en verde es peor que no tenerlo. Cambiar las versiones de JUnit o Surefire que gestiona Spring Boot para que ese motor funcione: más riesgo del que vale.

**Consecuencias:** cada regla es un test con nombre propio y Surefire dice cuál falla. Una regla nueva es un método `@Test` más en `ArquitecturaTest`. Si en el futuro se actualiza Spring Boot y se quiere `@ArchTest`, antes hay que comprobar con una regla que deba fallar que las reglas se ejecutan de verdad (`Tests run` distinto de 0).

## ADR-11 · Las capas del servidor se reconocen por el estereotipo de Spring, sin partir el paquete único

**Contexto:** todo el código de producción del servidor está en un solo paquete, `com.example.servidor`. Las reglas de capas de ArchUnit (`layeredArchitecture()`) se definen por paquetes, así que usarlas obligaría a mover casi todas las clases a paquetes nuevos (`controlador`, `servicio`, `modelo`) y a tocar sus tests, para un servidor de ocho clases.

**Decisión:** las capas se reconocen por el estereotipo de Spring, no por el paquete: `@RestController` es la capa web, `@Service` la de servicio, `@RestControllerAdvice` el manejo de errores, y lo que no lleva ninguno de esos (ni `@SpringBootApplication`) es modelo o DTO. Con esa clasificación, `ArquitecturaTest` (ADR-10) comprueba los nombres por estereotipo (`*Controller`, `*Service`, `*Advice`), las dependencias permitidas entre capas (un servicio no depende de `org.springframework.web..`, de `org.springframework.http..` ni de controladores o advices; el modelo y los DTOs no dependen de `org.springframework..`, aunque sí pueden usar `jakarta.validation`; un controlador no depende de otro controlador) y la inyección por constructor (`GeneralCodingRules.NO_CLASSES_SHOULD_USE_FIELD_INJECTION`, que prohíbe `@Autowired`, `@Value`, `@Inject` y `@Resource` en campos).

**Alternativas descartadas:** reorganizar el código en paquetes por capa y usar `layeredArchitecture()`: once o doce ficheros tocados para un cambio que el issue quería muy sencillo. Solo reglas genéricas (`GeneralCodingRules` y `slices().should().beFreeOfCycles()`): ninguna ata el test a una decisión del proyecto, y la regla de ciclos es vacía con un solo paquete.

**Consecuencias:** no cambia ningún fichero de `src/main`. Una clase nueva de producción tiene que llevar el estereotipo de su capa y el sufijo de nombre correspondiente, o será tratada como modelo o DTO y no podrá depender de Spring. Si algún día el servidor crece y se parte en paquetes, se añade entonces `layeredArchitecture()` sin tirar estas reglas, que siguen valiendo.
