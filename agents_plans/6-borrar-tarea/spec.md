---
type: plan
title: Especificación de borrar tarea
description: Criterios de aceptación para DELETE /tareas/{id} y el botón de borrar en el cliente.
---

# Especificación de borrar tarea

Define el comportamiento esperado del endpoint `DELETE /tareas/{id}` en el servidor y del botón de borrar de cada tarea en el cliente Angular.

## Intención

El usuario necesita poder eliminar tareas de su lista. El servidor expone el borrado a través de un endpoint REST estándar; el cliente añade un botón a cada tarea y, al recibir confirmación del servidor, retira la tarea de la vista sin recargar la página.

## Contexto

El servidor ya tiene `GET /tareas`, `POST /tareas` y `PATCH /tareas/{id}`. Los datos viven en memoria. El cliente Angular ya muestra la lista y permite crear y completar tareas. Este issue añade la operación de borrado en ambas capas.

El endpoint sigue el patrón de los existentes:
- Devuelve `ResponseEntity` con el código apropiado.
- Si el recurso no existe, devuelve 404 sin cuerpo, igual que `PATCH /tareas/{id}`.
- El cliente usa `HttpClient` y actualiza la lista local al recibir respuesta exitosa.

## Criterios de aceptación

### ESC-01 · DELETE /tareas/{id} elimina la tarea y devuelve 204

Una petición `DELETE /tareas/{id}` a una tarea existente responde 204 sin cuerpo. Tras el borrado, una petición `GET /tareas` no incluye esa tarea: ha desaparecido de la lista interna del servidor.

### ESC-02 · DELETE /tareas/{id} devuelve 404 si la tarea no existe

Una petición `DELETE /tareas/{id}` con un `id` que no corresponde a ninguna tarea almacenada responde 404 sin cuerpo. No modifica ninguna tarea.

### ESC-03 · Cada tarea de la lista tiene un botón de borrar

En la lista de tareas del cliente, cada elemento muestra un botón o control para borrar esa tarea concreta.

### ESC-04 · Al borrar con éxito, la tarea desaparece de la lista

Cuando el usuario pulsa el botón de borrar y el servidor responde 204, la tarea desaparece de la lista sin recargar la página.

### ESC-05 · Si el borrado falla, la tarea permanece en la lista

Cuando el servidor devuelve un error, la tarea permanece en la lista: el usuario no pierde el elemento aunque el servidor no pueda borrarlo.

### ESC-06 · Tests de API del endpoint DELETE /tareas/{id}

Existen tests de API (Spring Boot, `@SpringBootTest`) que verifican ESC-01 (204 y la tarea ya no está al hacer GET) y ESC-02 (404 para id inexistente).

## Decisiones

### 204 No Content para DELETE, sin cuerpo

**Contexto:** el issue especifica 204. La alternativa habitual es 200 con la tarea borrada como cuerpo, que el cliente ya tiene y no necesita recuperar.

**Decisión:** `DELETE /tareas/{id}` devuelve 204 sin cuerpo cuando la tarea existe y se borra. Si no existe, devuelve 404 sin cuerpo (igual que `PATCH /tareas/{id}` en el caso de no encontrado, ADR-08).

**Alternativas descartadas:** 200 con la tarea borrada: añade un cuerpo que el cliente no necesita si ya tiene la tarea en memoria local.

**Consecuencias:** `TareasController`, los tests de API y el cliente Angular esperan 204, no 200. Candidata a ADR: `servidor/ADR.md`.

### El cliente no muestra mensaje de error cuando el borrado falla

**Contexto:** `PATCH /tareas/{id}` ya establece el patrón: si la petición falla, el cliente revierte el estado sin mostrar ningún mensaje. Es coherente aplicar lo mismo a DELETE.

**Decisión:** si `DELETE /tareas/{id}` falla, el cliente no muestra ningún mensaje; la tarea permanece en la lista (ESC-05). Mejoras de UX (tostadas, alertas) quedan fuera de este issue.

**Alternativas descartadas:** mostrar un mensaje de error: añade complejidad que el issue no pide y que no existe en la app.

**Consecuencias:** el cliente solo elimina el elemento de la lista cuando recibe 204; en cualquier otro caso no hace nada.

## Documentación

- `servidor/ADR.md`: añadir ADR-09 con la decisión sobre 204 sin cuerpo para DELETE y el comportamiento en 404.

## Dudas

D-01 en `dudas.md`: ¿El cliente pide confirmación antes de borrar? Puede añadir un criterio ESC-07 si la persona lo decide.

## Descartado

- 200 con la tarea borrada como cuerpo: descartado, ver Decisiones.

## Fuera de alcance

Del issue:
- Editar el texto de una tarea.
- Persistencia en base de datos: todo va en memoria.
- Tests unitarios del cliente Angular.
