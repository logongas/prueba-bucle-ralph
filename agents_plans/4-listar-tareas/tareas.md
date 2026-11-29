---
type: plan
title: Tareas de listar tareas
description: Pasos ordenados para implementar GET /tareas en el servidor y la pantalla de la lista en el cliente.
sources:
  - resource: spec.md
revisado-contra: d27b1f27288a00c902ea9a3f93afa72f370b7268
---

# Tareas de listar tareas

Descompone en pasos pequeños y ordenados la implementación de los criterios de [spec.md](spec.md) (ESC-01 a ESC-04, ESC-06 y ESC-07): el endpoint `GET /tareas` en el servidor y la pantalla de la lista en el cliente.

## Intención

Que un usuario vea sus tareas en la pantalla principal, cumpliendo los criterios de aceptación de spec.md. Las tareas van de lo que sostiene todo (el almacén) a lo que se ve (el endpoint y la pantalla), para que cada paso se apoye en el anterior y quepa en una vuelta.

## Contexto

El servidor es Spring Boot 3 con almacenamiento en memoria. El issue #3 ya añadió el modelo `Tarea` (`id` entero largo, `texto`, `completada`), el almacén `TareasService` (lista en orden de inserción, `id` correlativos con `AtomicLong`, sin siembra) y el controlador `TareasController` con `POST /tareas` y `@CrossOrigin(origins = "http://localhost:4200")`. Como ya hay forma de crear tareas, el almacén no se siembra: puede arrancar vacío (ESC-07). El cliente es Angular 19 con `HttpClient` ya provisto (`cliente/src/app/app.config.ts`); su `AppComponent` hoy solo muestra el estado del servidor.

Las decisiones de contrato (nombres de campos en castellano `texto`/`completada`, `id` como entero largo) están en [spec.md](spec.md), «Decisiones», y en la wiki (`agents_wiki/servidor/ADR.md`, ADR-03 y ADR-06); aquí no se repiten. Este issue no tiene `diseno.md`: el contrato observable lo fija spec.md y estas tareas lo implementan sobre lo que ya hay del issue #3.

## Tareas

### TAREA-01 · Almacén `TareasService`: método que devuelve las tareas en orden de creación

El modelo `Tarea` y el almacén `TareasService` ya existen (issue #3), con la lista en orden de inserción e `id` correlativos. Falta exponer la lectura: añadir a `TareasService` un método que devuelva todas las tareas guardadas en el orden en que se añadieron (ESC-04), cada una con sus campos `id`, `texto` y `completada` (ESC-03), para que el endpoint de TAREA-02 las pueda listar. No se siembra con ejemplos: el almacén puede estar vacío. Devolver la lista de forma que el llamador no pueda alterar el almacén (copia o vista inmodificable).

Tests: unitarios

### TAREA-02 · Endpoint `GET /tareas`

Añadir al `TareasController` existente (el que ya atiende `POST /tareas` y lleva `@CrossOrigin(origins = "http://localhost:4200")`) un `@GetMapping("/tareas")` que devuelva la lista del almacén (método de TAREA-01) como array JSON. Responde HTTP 200 (ESC-01), el cuerpo es un array (ESC-02) cuyos elementos llevan `id`, `texto` y `completada` (ESC-03) en el orden de creación (ESC-04). Con el almacén vacío, devuelve un array vacío.

Tests: API

### TAREA-03 · Cliente: carga y muestra la lista de tareas al abrir

En el `AppComponent`, al iniciarse la pantalla principal, llamar a `GET http://localhost:8080/tareas` con `HttpClient` y mostrar las tareas recibidas (ESC-06). Definir un tipo `Tarea` (campos `id`, `texto`, `completada`) para tipar la respuesta y recorrer la lista en la plantilla mostrando el texto de cada tarea.

Tests: no

### TAREA-04 · Cliente: mensaje «No hay tareas» cuando la lista está vacía

En la pantalla principal, cuando la lista recibida está vacía, mostrar el texto exacto «No hay tareas» en lugar de la lista (ESC-07). Con tareas, se sigue viendo la lista de TAREA-03.

Tests: no

## Decisiones

### El almacén es una clase propia, no una lista dentro del controlador

**Contexto:** la lista de tareas en memoria puede vivir dentro del propio controlador o en una clase aparte. ESC-04 (orden de creación) es una regla comprobable sin HTTP.

**Decisión:** una clase/bean de almacén (`TareasService`) separada del `@RestController`; el issue #3 ya la creó así. El orden de inserción se prueba con tests unitarios rápidos (TAREA-01) y el test de API (TAREA-02) se centra en el contrato HTTP.

**Alternativas descartadas:** guardar la lista en el controlador: menos clases, pero ata las reglas de dominio al transporte HTTP y obliga a levantar el servidor para probarlas.

**Consecuencias:** `TareasService` es reutilizable por los issues de crear (ya lo usa `POST /tareas`), listar y completar tareas.

## Documentación

- `agents_wiki/servidor/ADR.md` ya tiene las decisiones de contrato que reutiliza `GET /tareas`: campos en castellano (ADR-06) e `id` como `Long` (ADR-03/ADR-06). Según [spec.md](spec.md), «Documentación», `GET /tareas` no requiere ADR nuevo salvo que al implementarlo surja una decisión propia.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

Lo de [spec.md](spec.md), «Fuera de alcance» (paginación y filtros; crear, completar o borrar; base de datos; tests unitarios del cliente). Además, por ser tareas de implementación:

- Ninguna tarea consiste en escribir tests: los tests los pide la línea `Tests:` de la tarea que hace el código, y los escribe la fase Creando tests.
</content>
</invoke>
