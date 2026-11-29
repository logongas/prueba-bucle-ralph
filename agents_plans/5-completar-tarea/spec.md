---
type: plan
title: Especificación de completar tarea
description: Qué tiene que hacer el endpoint PATCH /tareas/{id} y el cliente para marcar tareas como completadas, y cómo se comprueba.
---

# Especificación de completar tarea

Define el comportamiento esperado del endpoint `PATCH /tareas/{id}` en el servidor y de la casilla de completar en el cliente Angular.

## Intención

El usuario necesita poder marcar una tarea como hecha y verla destacada visualmente. El servidor expone el cambio de estado a través de un endpoint REST estándar; el cliente lo integra en la lista ya existente sin añadir pantallas nuevas.

## Contexto

El servidor ya tiene `GET /tareas` (lista todas las tareas) y `POST /tareas` (crea una tarea). El modelo `Tarea` ya incluye el campo `completada: boolean` inicializado a `false`. El cliente Angular ya muestra la lista de tareas pero sin casilla ni estilo para el estado completado. Los datos viven en memoria: no hay base de datos.

## Criterios de aceptación

### ESC-01 · PATCH /tareas/{id} devuelve 200 y la tarea con el nuevo valor de completada

Una petición `PATCH /tareas/{id}` con cuerpo `{"completada": true}` a una tarea existente responde 200 y un objeto JSON con los campos `id`, `texto` y `completada: true`.

Una petición `PATCH /tareas/{id}` con cuerpo `{"completada": false}` a una tarea completada responde 200 y un objeto JSON con `completada: false`. El endpoint permite marcar y desmarcar.

### ESC-02 · PATCH /tareas/{id} devuelve 404 si la tarea no existe

Una petición `PATCH /tareas/{id}` con un `id` que no corresponde a ninguna tarea almacenada responde 404. No modifica ninguna tarea.

### ESC-03 · GET /tareas refleja el cambio después de PATCH

Después de `PATCH /tareas/{id}` con `{"completada": true}`, una petición `GET /tareas` devuelve esa tarea con `completada: true`. El estado persiste en la misma instancia del servidor.

### ESC-04 · La lista del cliente muestra una casilla por tarea

Cada tarea de la lista del cliente muestra una casilla de verificación (`checkbox`). La casilla está marcada si `completada` es `true` y desmarcada si es `false`.

### ESC-05 · Las tareas completadas se muestran con el texto tachado

Una tarea cuyo `completada` sea `true` se muestra con el texto de la tarea visualmente tachado en la lista del cliente.

### ESC-06 · Marcar o desmarcar la casilla llama al endpoint y actualiza la vista

Al cambiar el estado de la casilla, el cliente envía `PATCH /tareas/{id}` con el nuevo valor de `completada`. Si la petición tiene éxito, la vista refleja el nuevo estado (tachado o no) sin recargar la página. Si falla, no cambia el estado visible.

### ESC-07 · Tests de API del endpoint PATCH /tareas/{id}

Existen tests de API (Spring Boot, `@SpringBootTest`) que verifican ESC-01 (200 con `completada: true` y con `completada: false`) y ESC-02 (404 para id inexistente).

## Decisiones

### 204 No Content descartado en favor de 200 con cuerpo

**Contexto:** PATCH puede responder 204 sin cuerpo o 200 con el recurso actualizado.

**Decisión:** 200 con la tarea completa, siguiendo el enunciado del issue («devuelve la tarea»). El cliente puede leer el estado guardado sin necesidad de un GET adicional.

**Alternativas descartadas:** 204 No Content: semánticamente válido, pero obliga al cliente a mantener el estado por su cuenta sin confirmación del servidor.

**Consecuencias:** `TareasController`, los tests de API y el cliente esperan 200 con cuerpo `Tarea` en la respuesta al PATCH.

## Documentación

Al implementar el endpoint, actualizar `agents_wiki/servidor/ADR.md` si se toman decisiones nuevas sobre el controlador (por ejemplo, cómo se devuelve el 404). La página `agents_wiki/comun/producto.md` puede mencionar la acción de completar.

## Dudas

Ninguna.

## Descartado

- 204 No Content como respuesta al PATCH: descartado, ver Decisiones.
- Validación del campo `completada` en el cuerpo del PATCH (por ejemplo, rechazar null con 400): fuera del alcance de este issue, no mencionado en el enunciado.

## Fuera de alcance

- Borrar o editar el texto de una tarea.
- Persistencia en base de datos: todo va en memoria.
- Tests unitarios del cliente Angular.
