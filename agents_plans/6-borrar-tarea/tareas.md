---
type: plan
title: Tareas de borrar tarea
description: Pasos para implementar DELETE /tareas/{id} en el servidor y el botón de borrar en el cliente Angular.
sources:
  - resource: spec.md
revisado-contra: 0e8feda7ae850aaaaf4db94be54ace2fedb2772c
---

# Tareas de borrar tarea

Implementar el borrado de tareas: el endpoint en el servidor Spring Boot y el botón en el cliente Angular.

## Intención

Traducir los criterios de aceptación de `spec.md` en pasos de implementación pequeños y ordenados, uno por capa. Cada tarea cabe en una vuelta.

## Contexto

El servidor ya tiene `GET /tareas`, `POST /tareas` y `PATCH /tareas/{id}` en `TareasController.java`. El almacén en memoria está en `TareasService.java` con los métodos `crearTarea`, `listarTareas` y `completarTarea`. El patrón de los endpoints existentes es: `ResponseEntity` con el código apropiado; 404 sin cuerpo si el recurso no existe (igual que `PATCH`). Los tests de API siguen el patrón de `TareasCompletarApiTest.java` con `@SpringBootTest`.

El cliente Angular tiene el componente principal en `app.component.ts` / `app.component.html`. Las llamadas HTTP las hace con `HttpClient`, y al recibir respuesta exitosa actualiza la lista local sin recargar la página.

D-01 está resuelta: el botón borra directamente, sin pedir confirmación.

## Tareas

### TAREA-01 · Endpoint DELETE /tareas/{id} en el servidor

Añadir `borrarTarea(Long id)` a `TareasService.java`: elimina la tarea de la lista y devuelve `Optional<Tarea>` (vacío si no existía). Añadir `@DeleteMapping("/{id}")` a `TareasController.java`: si `borrarTarea` devuelve la tarea, responde 204 sin cuerpo; si devuelve vacío, responde 404 sin cuerpo.

Ficheros: `servidor/src/main/java/com/example/servidor/TareasService.java`, `servidor/src/main/java/com/example/servidor/TareasController.java`.

Tests: API

### TAREA-02 · Botón de borrar en el cliente Angular

Añadir el método `borrarTarea(tarea: Tarea)` a `app.component.ts`: llama a `DELETE http://localhost:8080/tareas/{id}` y, si responde 204, quita la tarea del array local `tareas`. Si falla, no hace nada (la tarea permanece). Añadir un botón de borrar junto a cada tarea en `app.component.html`, ligado a `borrarTarea(tarea)`.

Ficheros: `cliente/src/app/app.component.ts`, `cliente/src/app/app.component.html`.

Tests: no

## Decisiones

Ninguna adicional a las de `spec.md`. El patrón `Optional<Tarea>` para el retorno de servicio sigue el de `completarTarea`.

## Documentación

- `servidor/ADR.md`: añadir ADR-09 con la decisión sobre 204 para DELETE (lo hará la fase Implementando al escribir el código, siguiendo la instrucción de `spec.md`).

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

Del issue:
- Editar el texto de una tarea.
- Persistencia en base de datos: todo va en memoria.
- Tests unitarios del cliente Angular.
