---
type: plan
title: Tareas de añadir tarea
description: Pasos de implementación de POST /tareas y el formulario del cliente con validación de texto.
sources:
  - resource: diseno.md
revisado-contra: d3fcfa978ac8b90c4ffc60ff775536d030eb94f6
---

# Tareas de añadir tarea

Pasos de implementación del endpoint `POST /tareas` y del formulario del cliente, en el orden en que deben ejecutarse.

## Intención

Convertir el diseño de `diseno.md` en pasos concretos que `do-factory-implementar` pueda ejecutar de uno en uno. Cada tarea es independiente del estado de las demás y cabe en una vuelta de implementación.

## Contexto

El servidor es Spring Boot 3.4.5 con Java 25 y Maven wrapper. Solo existe `HealthController`. El cliente es Angular 19 en modo standalone con `HttpClient` ya configurado. No hay base de datos: todo en memoria.

## Tareas

### TAREA-01 · Dependencia de validación y clases base del servidor

Añadir `spring-boot-starter-validation` al `servidor/pom.xml` y crear las tres clases nuevas en `com.example.servidor`:

- **`pom.xml`**: añadir la dependencia en la sección `<dependencies>`.
- **`Tarea.java`**: clase con los campos `Long id`, `String texto` y `boolean completada`, con constructor, getters y setter de `completada`. Sin anotaciones de persistencia.
- **`NuevaTareaRequest.java`**: clase con el campo `String texto` anotado con `@NotBlank(message = "El texto no puede estar vacío")` y `@Size(max = 200, message = "El texto no puede tener más de 200 caracteres")`, con getter.
- **`TareasService.java`**: `@Service` con `List<Tarea>` en memoria, `AtomicLong contadorId` iniciado a 0 y método `public Tarea crearTarea(String texto)` que asigna `contadorId.incrementAndGet()` como id, construye la tarea con `completada = false`, la añade a la lista y la devuelve.

Tests: no

### TAREA-02 · TareasController con POST /tareas

Crear `TareasController.java` en `com.example.servidor`:

- Anotado con `@RestController` y `@CrossOrigin(origins = "http://localhost:4200")`.
- Inyecta `TareasService` por constructor.
- Método `crearTarea(@Valid @RequestBody NuevaTareaRequest request)` anotado con `@PostMapping("/tareas")` que llama a `tareasService.crearTarea(request.getTexto())` y devuelve `ResponseEntity.status(HttpStatus.CREATED).body(tarea)`.

Tests: API

### TAREA-03 · ValidacionAdvice para Problem Details 400

Crear `ValidacionAdvice.java` en `com.example.servidor`:

- Anotado con `@RestControllerAdvice`.
- Extiende `ResponseEntityExceptionHandler`.
- Redefine `handleMethodArgumentNotValid(MethodArgumentNotValidException ex, HttpHeaders headers, HttpStatusCode status, WebRequest request)`:
  - Extrae el primer mensaje de error del `BindingResult` de la excepción.
  - Construye un `ProblemDetail` con `status = 400` y `detail = <mensaje>`.
  - Devuelve `ResponseEntity` con ese `ProblemDetail` y cabecera `Content-Type: application/problem+json`.

Tests: API

### TAREA-04 · Cambios en el cliente Angular

Actualizar `cliente/src/app/app.component.ts` y `app.component.html`:

**`app.component.ts`:**
- Añadir `FormsModule` a la lista `imports` del `@Component`.
- Añadir propiedad `textoNuevaTarea = ''`.
- Añadir propiedad `mensajeError = ''`.
- Añadir método `anadirTarea()` que llama `this.http.post<{id: number, texto: string, completada: boolean}>('http://localhost:8080/tareas', {texto: this.textoNuevaTarea})` con observer `{next: ..., error: ...}`:
  - `next`: asigna `this.textoNuevaTarea = ''` y `this.mensajeError = ''`.
  - `error`: asigna `this.mensajeError = err.error?.detail ?? ''`.

**`app.component.html`:**
```html
<input [(ngModel)]="textoNuevaTarea" />
<div>{{ mensajeError }}</div>
<button (click)="anadirTarea()">Añadir</button>
```

Tests: no

## Decisiones

Nada que añadir: las decisiones de diseño están en `diseno.md`.

## Documentación

- `agents_wiki/comun/glosario.md` — entrada «tarea»: la crea TAREA-01 o TAREA-02 (donde quede más natural).
- `agents_wiki/servidor/ADR.md` — decisiones de CORS, `AtomicLong` y `@RestControllerAdvice`: las añade TAREA-03.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- Tests unitarios del cliente (lo dice el issue).
- Listar y completar tareas: issues separados.
