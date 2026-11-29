---
type: plan
title: Tareas para cambiar el límite del texto a 255 caracteres
description: Pasos para aumentar el límite de NuevaTareaRequest de 200 a 255 y actualizar ADR-07.
---

# Tareas para cambiar el límite del texto a 255 caracteres

Cambiar el límite de validación `@Size` del campo `texto` en `NuevaTareaRequest` de 200 a 255 caracteres, actualizar el mensaje de error y la decisión ADR-07 de la wiki.

## Intención

El issue pide un único cambio funcional en el servidor: aumentar el máximo de caracteres del campo `texto` de 200 a 255. No cambia ninguna otra regla de validación ni el cliente. La wiki debe reflejar el nuevo límite en ADR-07.

## Contexto

- `servidor/src/main/java/com/example/servidor/NuevaTareaRequest.java` tiene `@Size(max = 200, message = "El texto no puede tener más de 200 caracteres")`.
- `servidor/src/test/java/com/example/servidor/TareasValidacionApiTest.java` tiene el test `texto201CaracteresDa400ConProblemDetail` que usa 201 caracteres.
- `agents_wiki/servidor/ADR.md` tiene ADR-07 con el límite de 200.

## Tareas

### TAREA-01 · Cambiar el límite de 200 a 255 en NuevaTareaRequest

En `servidor/src/main/java/com/example/servidor/NuevaTareaRequest.java`:

- Cambiar `@Size(max = 200, message = "El texto no puede tener más de 200 caracteres")` por `@Size(max = 255, message = "El texto no puede tener más de 255 caracteres")`.

Tests: API

### TAREA-02 · Actualizar ADR-07 en la wiki

En `agents_wiki/servidor/ADR.md`, en ADR-07:

- Cambiar «límite de 200 caracteres» a «límite de 255 caracteres» en el título del ADR.
- Actualizar la **Decisión**: el `@Size` pasa a `max = 255` y el mensaje a «El texto no puede tener más de 255 caracteres».
- Actualizar las **Consecuencias**: el mensaje de error pasa a ser «El texto no puede tener más de 255 caracteres».

Tests: no

## Decisiones

Ninguna.

## Documentación

- `agents_wiki/servidor/ADR.md`: ADR-07 pasa a reflejar el límite de 255 y el nuevo mensaje de error.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- El cliente (el issue lo excluye explícitamente).
- Cualquier otra validación del texto (vacío, solo espacios).
