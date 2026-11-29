---
type: plan
title: Especificación del contador de tareas pendientes
description: Qué tiene que hacer el contador de tareas pendientes y cómo se comprueba.
---

# Especificación del contador de tareas pendientes

Un texto encima de la lista de tareas que muestra cuántas tareas quedan pendientes y se actualiza al instante cuando se añade, completa o borra una tarea.

## Intención

Que la persona sepa de un vistazo cuántas tareas le quedan, sin tener que contarlas en la lista.

## Contexto

El cliente (Angular) gestiona el estado de las tareas en el array `tareas: Tarea[]` del componente `AppComponent` (`cliente/src/app/app.component.ts`). La lista se renderiza en `app.component.html`. El servidor no cambia.

Una tarea está pendiente cuando su campo `completada` es `false`. El contador cuenta las tareas con `completada === false`.

Aviso de implementación: el método `anadirTarea()` actualmente no añade la tarea nueva al array local (`this.tareas`) al recibir la respuesta 201 del servidor; la lista no se actualiza al añadir. Para cumplir ESC-04, la implementación deberá actualizar el array local al añadir una tarea.

## Criterios de aceptación

### ESC-01 · El contador aparece encima de la lista

Cuando `tareas.length > 0` (hay al menos una tarea, pendiente o completada), aparece encima de la lista un texto con el número de tareas pendientes.

### ESC-02 · El contador no aparece si no hay ninguna tarea

Cuando `tareas.length === 0`, la plantilla ya muestra «No hay tareas» y el contador no se muestra.

### ESC-03 · El texto del contador tiene el formato «N/M tareas»

El texto del contador es «N/M tareas», donde N es el número de tareas pendientes y M es el total de tareas.

Ejemplos: con 3 pendientes y 5 tareas en total, «3/5 tareas»; con 0 pendientes, «0/5 tareas».

### ESC-04 · El contador se actualiza al añadir una tarea

Al añadir una tarea con éxito (respuesta 201 del servidor), el número de tareas pendientes del contador aumenta en 1, sin recargar la página.

### ESC-05 · El contador se actualiza al completar o descompletar una tarea

Al marcar una tarea como completada (respuesta 200 del servidor), el número de pendientes del contador disminuye en 1. Al desmarcarla, aumenta en 1. Sin recargar la página.

### ESC-06 · El contador se actualiza al borrar una tarea

Al borrar una tarea con éxito (respuesta 204 del servidor), el contador refleja el nuevo número de pendientes sin recargar la página. Si la tarea borrada estaba completada, el número de pendientes no cambia.

## Decisiones

Ninguna candidata a ADR.

## Documentación

La wiki no documenta el cliente. No hay páginas de wiki que cambien.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- El servidor.
- Filtrar la lista por estado.
- Animaciones o transiciones en el contador.
