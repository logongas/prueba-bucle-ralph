---
type: plan
title: Diseño de añadir tarea
description: Contrato de la API POST /tareas, modelo de datos, almacenamiento en memoria y flujo del cliente.
sources:
  - resource: spec.md
revisado-contra: 2a7b2e4f3ffe5bd41ef7fa021018900ad80ecf7f
---

# Diseño de añadir tarea

Concreta la implementación del endpoint `POST /tareas` y del formulario del cliente: qué clases se crean, qué contratos exponen y cómo se conectan.

## Intención

Traducir los criterios de `spec.md` en un contrato concreto (rutas, cuerpos, códigos) y en un mapa de clases que `tareas.md` pueda convertir en pasos de trabajo. No prescribe cómo escribir cada método, solo qué debe existir y qué responsabilidad tiene cada pieza.

## Contexto

El servidor es Spring Boot 3.4.5 con Java 25 y el empaquetador Maven wrapper. El único controlador existente es `HealthController`, que usa `@CrossOrigin` a nivel de clase y devuelve un `Map`. El cliente es Angular 19 en modo standalone con `HttpClient` ya configurado en `app.config.ts`. Las peticiones van de `http://localhost:4200` a `http://localhost:8080`.

## Modelo de datos

**Tarea** (clase Java y cuerpo JSON de la respuesta):

| Campo Java | Tipo | Campo JSON | Notas |
|---|---|---|---|
| `id` | `Long` | `id` | Asignado por el servidor; empieza en 1 |
| `texto` | `String` | `texto` | El que envía el cliente |
| `completada` | `boolean` | `completada` | Siempre `false` al crear |

**Cuerpo de la petición** (`NuevaTareaRequest`):

| Campo JSON | Tipo | Validación | Notas |
|---|---|---|---|
| `texto` | `string` | `@NotBlank(message = "El texto no puede estar vacío")`, `@Size(max = 200, message = "El texto no puede tener más de 200 caracteres")` | El texto de la tarea nueva |

## Contrato de la API

### POST /tareas

| | Valor |
|---|---|
| URL | `http://localhost:8080/tareas` |
| Método | POST |
| Content-Type | `application/json` |
| CORS | `Access-Control-Allow-Origin: http://localhost:4200` |

**Petición:**

```json
{ "texto": "Comprar leche" }
```

**Respuesta 201 Created:**

```json
{ "id": 1, "texto": "Comprar leche", "completada": false }
```

**Respuesta 400 Bad Request** (texto vacío, solo espacios o de más de 200 caracteres):

```json
{
  "type": "about:blank",
  "title": "Bad Request",
  "status": 400,
  "detail": "El texto no puede estar vacío",
  "instance": "/tareas"
}
```

`Content-Type: application/problem+json` (RFC 9457). El campo `detail` lleva el mensaje en castellano de la anotación que falló.

## Almacenamiento en memoria

La lista de tareas y el contador de IDs viven en `TareasService` (un `@Service` de Spring, singleton por defecto):

- `private final List<Tarea> tareas = new ArrayList<>()` — lista de todas las tareas creadas.
- `private final AtomicLong contadorId = new AtomicLong(0)` — contador de IDs. Ver Decisiones.
- `public Tarea crearTarea(String texto)` — asigna `contadorId.incrementAndGet()` como id, construye la `Tarea` con `completada = false`, la añade a la lista y la devuelve.

Las tareas se pierden al reiniciar el servidor (almacenamiento en memoria, según el issue).

## Dependencias del servidor

Además de `spring-boot-starter-web`, se añade al `pom.xml`:

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-validation</artifactId>
</dependency>
```

Necesaria para las anotaciones `@NotBlank` y `@Size` en `NuevaTareaRequest`.

## Clases nuevas en el servidor

| Clase | Paquete | Responsabilidad |
|---|---|---|
| `Tarea` | `com.example.servidor` | Modelo de dominio: campos `id`, `texto`, `completada` |
| `NuevaTareaRequest` | `com.example.servidor` | Cuerpo de la petición: campo `texto` con `@NotBlank` y `@Size(max = 200)` |
| `TareasService` | `com.example.servidor` | Lista en memoria, contador de IDs, método `crearTarea` |
| `TareasController` | `com.example.servidor` | Endpoint `POST /tareas` con `@Valid`, CORS, delega en `TareasService` |
| `ValidacionAdvice` | `com.example.servidor` | `@RestControllerAdvice` que captura `MethodArgumentNotValidException` y devuelve 400 con `ProblemDetail` |

`TareasController` usa `@CrossOrigin(origins = "http://localhost:4200")` a nivel de clase (mismo patrón que `HealthController`) y devuelve `ResponseEntity<Tarea>` con `HttpStatus.CREATED`. El parámetro `@RequestBody NuevaTareaRequest` lleva `@Valid` para activar la validación.

## Flujo del servidor

**Caso éxito:**

```
Cliente → POST /tareas {"texto":"Comprar leche"}
  → TareasController.crearTarea(@Valid @RequestBody NuevaTareaRequest)
    → TareasService.crearTarea(request.getTexto())
      → contadorId.incrementAndGet()
      → new Tarea(id, texto, false)
      → tareas.add(tarea)
      → return tarea
    → ResponseEntity.status(201).body(tarea)
  ← 201 {"id":1,"texto":"Comprar leche","completada":false}
```

**Caso error de validación:**

```
Cliente → POST /tareas {"texto":""}
  → TareasController.crearTarea(@Valid @RequestBody NuevaTareaRequest)
    → MethodArgumentNotValidException (anotación @NotBlank no satisfecha)
  → ValidacionAdvice.handleMethodArgumentNotValid(...)
    → ProblemDetail.forStatus(400)
    → detail = primer mensaje de error de validación en castellano
    → ResponseEntity con Content-Type: application/problem+json
  ← 400 {"type":"about:blank","status":400,"detail":"El texto no puede estar vacío",...}
```

## Cambios en el cliente

**`app.component.ts`:**

- Propiedad `textoNuevaTarea = ''`.
- Propiedad `mensajeError = ''`.
- Método `anadirTarea()` que llama a `POST http://localhost:8080/tareas` con `{texto: this.textoNuevaTarea}` usando un observer con dos callbacks:
  - `next`: asigna `this.textoNuevaTarea = ''` y `this.mensajeError = ''`.
  - `error`: asigna `this.mensajeError` al valor de `err.error.detail` (el campo `detail` del Problem Details).
- Añadir `FormsModule` a la lista `imports` del `@Component`. Ver Decisiones.

**`app.component.html`:**

```html
<input [(ngModel)]="textoNuevaTarea" />
<div>{{ mensajeError }}</div>
<button (click)="anadirTarea()">Añadir</button>
```

## Flujo del cliente

```
Usuario escribe texto → pulsa «Añadir»
  → anadirTarea()
    → POST /tareas {texto: textoNuevaTarea}

Respuesta 201:
      ← 201 {id, texto, completada: false}
    → textoNuevaTarea = ''   // campo vacío
    → mensajeError = ''      // sin mensaje de error

Respuesta 400:
      ← 400 {status: 400, detail: "El texto no puede estar vacío", ...}
    → mensajeError = detail  // div muestra el error encima del botón
                             // textoNuevaTarea sin cambios (conserva lo escrito)
```

## Decisiones

### CORS con @CrossOrigin en el controlador, no configuración global

- **Contexto.** El cliente Angular corre en `http://localhost:4200` y el servidor en `http://localhost:8080`. Sin CORS, el navegador bloqueará las peticiones. Hay dos sitios para configurarlo: anotación `@CrossOrigin` por controlador o un bean `WebMvcConfigurer` global.
- **Decisión.** Anotar `TareasController` con `@CrossOrigin(origins = "http://localhost:4200")`, igual que `HealthController`.
- **Alternativas descartadas.** Configuración global (`WebMvcConfigurer`): añade un bean extra sin ventaja cuando solo hay dos controladores con la misma necesidad.
- **Consecuencias.** Cada controlador declara explícitamente su CORS. Si se añaden más controladores, se repite la anotación o se migra a configuración global en ese momento.

### AtomicLong para el contador de IDs

- **Contexto.** El ID de cada tarea debe ser único y crecer con cada creación (ESC-02). La lista está en un singleton de Spring; si dos peticiones llegan a la vez, `list.size() + 1` puede devolver el mismo valor.
- **Decisión.** Usar `AtomicLong.incrementAndGet()` como contador.
- **Alternativas descartadas.** `list.size() + 1`: no es seguro en concurrencia. `synchronized`: más código para el mismo resultado.
- **Consecuencias.** El primer ID es 1 y cada llamada obtiene el siguiente valor sin colisiones.

### Clase Tarea sin separar en DTO y entidad

- **Contexto.** La aplicación guarda en memoria, no en base de datos. No hay mapeo ORM ni capas que impongan la separación.
- **Decisión.** Una sola clase `Tarea` sirve como modelo de dominio y como cuerpo de la respuesta JSON.
- **Alternativas descartadas.** Separar en entidad + DTO: complejidad innecesaria sin persistencia.
- **Consecuencias.** Si se añade base de datos en el futuro, habrá que separar. Suficiente para el alcance actual.

### FormsModule con [(ngModel)] para el formulario del cliente

- **Contexto.** El cliente necesita un campo de texto ligado a una propiedad del componente. Angular ofrece formularios de plantilla (`[(ngModel)]` con `FormsModule`) y formularios reactivos (`FormControl`/`FormGroup`).
- **Decisión.** Usar `FormsModule` con `[(ngModel)]` en el componente standalone.
- **Alternativas descartadas.** Formularios reactivos: más código para un único campo. Binding manual (`[value]` + `(input)`): posible pero no idiomático para este caso.
- **Consecuencias.** `FormsModule` se añade a la lista `imports` del `@Component`. Sin impacto en el bundle en producción con tree-shaking.

### @RestControllerAdvice que extiende ResponseEntityExceptionHandler para Problem Details

- **Contexto.** Con `spring-boot-starter-validation` y `@Valid`, Spring lanza `MethodArgumentNotValidException` cuando la validación falla. Hay varias formas de capturar ese error y devolver Problem Details con un `detail` en castellano.
- **Decisión.** Crear `ValidacionAdvice` anotado con `@RestControllerAdvice` que extiende `ResponseEntityExceptionHandler` y redefine `handleMethodArgumentNotValid` para extraer el primer mensaje de validación y ponerlo en el campo `detail` del `ProblemDetail`.
- **Alternativas descartadas.** `spring.mvc.problemdetails.enabled=true`: la persona comprobó en D-01 que solo pone `detail: "Invalid request content."`, sin el mensaje en castellano. `@ExceptionHandler` sin extender `ResponseEntityExceptionHandler`: posible, pero prescinde de la infraestructura de Spring para construir la respuesta correctamente.
- **Consecuencias.** El campo `detail` lleva el mensaje del constraint que falló (p. ej. «El texto no puede estar vacío»).
- **Candidata a ADR:** `agents_wiki/servidor/ADR.md`

## Documentación

- `agents_wiki/comun/glosario.md` — entrada «tarea» con sus campos (`id`, `texto`, `completada`). La crea `do-factory-implementar`.
- `agents_wiki/servidor/ADR.md` — decisiones de CORS con `@CrossOrigin`, `AtomicLong` para IDs y `@RestControllerAdvice` para Problem Details. Las añade `do-factory-implementar`.

## Dudas

Ninguna.

## Descartado

- Configuración global de CORS (`WebMvcConfigurer`): ver Decisiones.
- Separación entidad/DTO en el servidor: ver Decisiones.
- Formularios reactivos en el cliente: ver Decisiones.

## Fuera de alcance

- Listar y completar tareas: issues separados.
- Persistencia entre reinicios.
