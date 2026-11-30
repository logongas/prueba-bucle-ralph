---
type: plan
title: Tareas del contador de tareas pendientes
description: Pasos para dar por bueno el contador «N/M tareas» ya existente y dejar apuntado el texto sin tareas pendientes.
---

# Tareas del contador de tareas pendientes

Comprobar que el contador de tareas pendientes encima de la lista ya cumple lo que pide el issue, y dejar en `dudas.md` el texto para cuando no queda ninguna pendiente.

## Intención

El issue #10 ya dejó el contador «N/M tareas» (`cliente/src/app/app.component.html:8`, getter `tareasPendientes` en `app.component.ts`), y `anadirTarea()` ya actualiza `this.tareas`. Repetirlo sería duplicar código. Lo que falta de verdad es el texto cuando no queda ninguna pendiente, y lo decide la persona.

## Contexto

- Cuerpo del issue: contador de pendientes (no completadas) encima de la lista, actualizado al crear, completar o borrar sin recargar; servidor sin cambios; texto sin pendientes a decidir por la persona.
- Hoy, con tareas pero todas completadas, la plantilla muestra «0/M tareas». No se cambia hasta que la persona decida (D-01 de `dudas.md`).
- Tests existentes del contador: `cliente/src/app/app.component.spec.ts` (bloque «TAREA-02 · tareasPendientes y contador»), que ya cubren crear, completar, descompletar y borrar.

## Tareas

### TAREA-01 · Comprobar el contador existente y cubrir el caso «todas completadas»

No se cambia código de producción. Comprobar que el contador `{{ tareasPendientes }}/{{ tareas.length }} tareas` se actualiza al crear, completar, descompletar y borrar, sin recargar. Añadir en `app.component.spec.ts` el caso que falta: con tareas y todas completadas, `tareasPendientes` es 0 y la plantilla sigue mostrando el contador (con el texto actual, que cambiará cuando se resuelva D-01).

Fichero: `cliente/src/app/app.component.spec.ts` (solo si falta el caso).

Tests: unitarios

## Decisiones

- **Contador ya existente**. Contexto: el issue #10 ya lo implementó. Decisión: no se reimplementa; la única tarea es comprobarlo. Alternativas descartadas: rehacer el contador (duplica código). Consecuencias: el plan no toca código de producción.

Ninguna candidata a ADR.

## Documentación

La wiki no documenta el cliente. No hay páginas de wiki que cambien.

## Dudas

Una abierta, en `dudas.md`: D-01, el texto exacto cuando no queda ninguna tarea pendiente. Cuando se resuelva, se añadirá una tarea para aplicarlo.

## Descartado

Reimplementar el contador o el arreglo de `anadirTarea()`: ya existen.

## Fuera de alcance

- El servidor.
- Filtrar la lista por estado.
- El texto cuando no hay pendientes (pendiente de D-01).
