---
type: plan
title: Especificación de añadir tarea
description: Criterios de aceptación de POST /tareas, el formulario del cliente y los tests de API.
---

# Especificación de añadir tarea

Define los criterios que deben cumplirse para dar por terminado el issue #3.

## Intención

Fijar qué debe ser observable y comprobable al terminar el issue, sin prescribir la implementación. Los criterios los usan las fases de implementación, tests y depuración para saber cuándo está hecho.

## Contexto

El proyecto es una lista de tareas sin base de datos: un servidor Spring Boot con API REST y un cliente Angular (esqueleto construido en el issue #1). Este issue añade la primera funcionalidad real: crear una tarea. Las tareas se guardan en memoria del servidor; no se usa base de datos ni fichero. Los issues de listar y completar vienen después.

## Criterios de aceptación

### ESC-01 · POST /tareas devuelve la tarea creada con 201

Con el servidor arrancado, `POST http://localhost:8080/tareas` con body JSON `{"texto":"Comprar leche"}` devuelve:
- HTTP 201 Created.
- Cuerpo JSON con tres campos: `id` (número entero positivo), `texto` (el mismo valor enviado) y `completada` (false).

### ESC-02 · El identificador de cada tarea es único

Dos llamadas consecutivas a `POST /tareas` devuelven tareas con identificadores distintos. El primer `id` asignado es 1; cada llamada siguiente obtiene un valor mayor.

### ESC-03 · Formulario en la pantalla principal

Con el cliente corriendo en `http://localhost:4200`, la pantalla principal muestra un campo de texto y un botón con el texto «Añadir».

### ESC-04 · Al añadir, el campo de texto se vacía

Después de escribir texto en el campo y pulsar «Añadir», el cliente envía `POST /tareas` al servidor (ESC-01) y el campo queda vacío.

### ESC-05 · Test de API de POST /tareas

Existe al menos un test `@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)` que:
- Hace `POST /tareas` con un cuerpo `{"texto":"..."}`.
- Verifica que el código de respuesta es 201.
- Verifica que el cuerpo contiene `id` (número), `texto` (el enviado) y `completada: false`.

El test pasa dentro de `cd servidor && ./mvnw test`.

### ESC-06 · POST /tareas con texto vacío o solo espacios devuelve 400

Con el servidor arrancado, `POST http://localhost:8080/tareas` con `{"texto":""}` o `{"texto":"   "}` devuelve:
- HTTP 400 Bad Request.
- `Content-Type: application/problem+json`.
- Cuerpo con un campo `detail` en castellano (p. ej. «El texto no puede estar vacío»).

### ESC-07 · POST /tareas con texto de más de 200 caracteres devuelve 400

Con el servidor arrancado, `POST http://localhost:8080/tareas` con un `texto` de 201 o más caracteres devuelve:
- HTTP 400 Bad Request.
- `Content-Type: application/problem+json`.
- Cuerpo con un campo `detail` en castellano sobre la longitud máxima.

### ESC-08 · El cliente muestra el error de validación

Cuando el servidor responde 400 a `POST /tareas`:
- Aparece un `div` encima del botón «Añadir» con el texto del campo `detail` del cuerpo de error.
- El campo de texto conserva lo que el usuario había escrito.

Al añadir una tarea con éxito (201), ese `div` queda vacío.

### ESC-09 · Tests de API de los casos de error 400

Existen tests `@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)` que:
- Hacen `POST /tareas` con `texto` vacío y verifican: código 400, `Content-Type: application/problem+json`, campo `detail` no nulo.
- Hacen `POST /tareas` con un `texto` de 201 caracteres y verifican: código 400, `Content-Type: application/problem+json`, campo `detail` no nulo.

Los tests pasan dentro de `cd servidor && ./mvnw test`.

## Decisiones

### 201 Created para POST /tareas

- **Contexto.** El endpoint crea un recurso nuevo. En REST, POST que crea devuelve 201 Created; 200 OK es para respuestas a operaciones que no crean.
- **Decisión.** `POST /tareas` devuelve 201 Created.
- **Descartado.** 200 OK: semánticamente incorrecto para la creación de un recurso.
- **Consecuencias.** `diseno.md`, los tests y el cliente deben esperar 201, no 200.

### Nombres de campos en castellano

- **Contexto.** Es la primera entidad del dominio. El glosario aún no existe. Se decide el idioma de los campos del JSON.
- **Decisión.** Los campos del JSON siguen el vocabulario del dominio en castellano: `texto`, `completada`. El campo `id` es universal y se mantiene en inglés.
- **Descartado.** Inglés puro (`text`, `completed`): distancia innecesaria con el dominio en castellano. Mezcla inconsistente: peor que cualquiera de los dos extremos.
- **Consecuencias.** El glosario, las clases Java, el cliente Angular y los tests usarán los mismos nombres.

### Almacenamiento en memoria

- **Contexto.** El issue lo indica explícitamente: «Las tareas se guardan en memoria».
- **Decisión.** Las tareas se guardan en una lista en memoria del servidor. No se usa base de datos ni fichero.
- **Descartado.** Base de datos (H2, PostgreSQL…): fuera de alcance por decisión del issue.
- **Consecuencias.** Las tareas se pierden al reiniciar el servidor. Suficiente para el alcance actual.

### 400 Bad Request para validación de texto, no 422

- **Contexto.** El servidor rechaza textos vacíos, de solo espacios o de más de 200 caracteres. Los dos códigos candidatos son 400 y 422. La respuesta recomendada en D-01 era 422, pero la persona decidió 400.
- **Decisión.** Usar 400 Bad Request, tal como decidió la persona en D-01. Spring Boot con `spring-boot-starter-validation` lo emite de forma nativa cuando `@Valid` falla, y el `@RestControllerAdvice` que redefine `handleMethodArgumentNotValid` recibe ese código sin forzarlo.
- **Alternativas descartadas.** 422 Unprocessable Entity: semánticamente más preciso para fallos de reglas de negocio, pero la persona eligió 400.
- **Consecuencias.** `diseno.md`, los tests y el cliente deben esperar 400, no 422.
- **Candidata a ADR:** `agents_wiki/servidor/ADR.md`

## Documentación

- `agents_wiki/comun/glosario.md` — se creará con la entrada «tarea» y sus campos (`id`, `texto`, `completada`).
- `agents_wiki/servidor/ADR.md` — se añadirán las decisiones de 201 Created, nombres en castellano y 400 para validación.

## Dudas

Ninguna.

## Descartado

- 200 OK para POST /tareas: ver Decisiones.
- Base de datos: lo descarta el issue.

## Fuera de alcance

- Listar las tareas en pantalla y completarlas: issues separados (lo dice el issue).
- Tests unitarios del cliente: lo dice el issue.
- Persistencia entre reinicios del servidor.
- CORS como criterio propio: es requisito de implementación para que ESC-04 funcione, no un comportamiento a verificar por separado.
