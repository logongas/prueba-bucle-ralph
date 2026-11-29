---
type: plan
title: Especificación de listar tareas
description: Criterios de aceptación del endpoint GET /tareas y de la pantalla del cliente que muestra la lista.
---

# Especificación de listar tareas

Define los criterios observables que deben cumplir el endpoint `GET /tareas` del servidor y la pantalla del cliente que muestra las tareas.

## Intención

Que un usuario pueda ver todas sus tareas en la pantalla principal. El servidor expone los datos y el cliente los presenta; si no hay ninguna, el cliente lo comunica con claridad.

## Contexto

El servidor es Spring Boot 3 con almacenamiento en memoria (sin base de datos). El issue #3 ya añadió el modelo `Tarea`, el almacén `TareasService` y el endpoint `POST /tareas`, con los campos del JSON en castellano (`texto`, `completada`) y el `id` como entero largo; esas decisiones están en la wiki (`agents_wiki/servidor/ADR.md`, ADR-06 para los campos y ADR-03 para el `id`). Como ya hay forma de crear tareas, el almacén no se siembra con ejemplos: al arrancar puede estar vacío, y el cliente lo comunica (ESC-07). El cliente es Angular 19 con `HttpClient`.

## Criterios de aceptación

### ESC-01 · GET /tareas devuelve 200

`GET /tareas` responde con HTTP 200.

### ESC-02 · La respuesta es un array JSON de tareas

El cuerpo de la respuesta es un array JSON. Cada elemento es un objeto tarea con los campos de ESC-03.

### ESC-03 · Cada tarea tiene id, texto y completada

Cada tarea del array contiene:
- `id`: entero largo único, asignado en creación.
- `texto`: cadena con el enunciado de la tarea.
- `completada`: booleano, `false` en las tareas recién creadas.

### ESC-04 · Las tareas aparecen en orden de creación

El array devuelve las tareas en el mismo orden en que se añadieron al almacén.

### ESC-06 · El cliente muestra la lista al cargar

Cuando se abre la pantalla principal, el cliente llama a `GET /tareas` y muestra las tareas recibidas.

### ESC-07 · Sin tareas, el cliente muestra «No hay tareas»

Si el array de tareas está vacío, la pantalla muestra el texto exacto «No hay tareas» en lugar de la lista.

## Decisiones

El contrato del objeto tarea (campos del JSON en castellano, `id` como entero largo) ya está decidido y en la wiki, porque lo fijó el issue #3 al crear el modelo `Tarea` y `POST /tareas`:

- **Campos del JSON en castellano, salvo `id`**: `agents_wiki/servidor/ADR.md`, ADR-06. `GET /tareas` devuelve los mismos campos (`id`, `texto`, `completada`).
- **El `id` es un entero largo (`Long`)**: `agents_wiki/servidor/ADR.md`, ADR-03 y ADR-06; el orden de inserción da IDs correlativos.

`GET /tareas` reutiliza ese contrato tal cual; esta especificación no introduce ninguna decisión nueva ni candidata a ADR.

## Documentación

- Los campos en castellano (ADR-06) y el `id` como `Long` (ADR-03/ADR-06) ya están en `agents_wiki/servidor/ADR.md`; `GET /tareas` reutiliza ese contrato y no requiere ADR nuevo salvo que al implementarlo surja una decisión propia.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- Paginación o filtros sobre la lista.
- Crear, completar o borrar tareas: cada operación va en su propio issue.
- Base de datos: todo en memoria.
- Tests unitarios del cliente.
