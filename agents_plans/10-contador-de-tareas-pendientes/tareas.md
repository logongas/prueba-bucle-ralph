---
type: plan
title: Tareas del contador de tareas pendientes
description: Pasos de implementación del contador de tareas pendientes en el cliente Angular.
sources:
  - resource: spec.md
revisado-contra: c3d05a98092d5ba6c658de082feadc46ec4f9f54
---

# Tareas del contador de tareas pendientes

Implementar el contador «N/M tareas» en el cliente Angular: corregir `anadirTarea()` para que actualice el array local, añadir un getter que cuente las tareas pendientes y mostrar el texto del contador encima de la lista.

## Intención

Que la implementación sea incremental y comprobable: primero se arregla el fallo existente en `anadirTarea()` (sin él, ESC-04 no puede cumplirse), y luego se añade el contador en componente y plantilla.

## Contexto

Ver [spec.md](spec.md). El componente relevante es `cliente/src/app/app.component.ts` y su plantilla `app.component.html`. El array `tareas: Tarea[]` del componente es la fuente de verdad del cliente; el contador se deriva de él.

Aviso: `anadirTarea()` actualmente no añade la tarea nueva a `this.tareas` al recibir la respuesta 201 del servidor; la TAREA-01 lo corrige.

## Tareas

### TAREA-01 · Corregir `anadirTarea()` para actualizar el array local

Cambiar el callback `next` de `anadirTarea()` para que empuje la tarea creada al array `this.tareas`. El servidor devuelve en el cuerpo del 201 el objeto `{id, texto, completada}` de la tarea creada; hay que añadirlo al array.

Fichero: `cliente/src/app/app.component.ts`, método `anadirTarea()`.

Antes:
```
next: () => {
  this.textoNuevaTarea = '';
  this.mensajeError = '';
},
```
Después:
```
next: (tareaCreada) => {
  this.tareas.push(tareaCreada);
  this.textoNuevaTarea = '';
  this.mensajeError = '';
},
```

Cubre: ESC-04.

Tests: unitarios

### TAREA-02 · Añadir el getter `tareasPendientes` y mostrar el contador en la plantilla

Añadir en `AppComponent` un getter que devuelva el número de tareas pendientes:

```typescript
get tareasPendientes(): number {
  return this.tareas.filter(t => !t.completada).length;
}
```

Añadir en `app.component.html`, dentro del bloque `@else`, justo antes de `<ul>`, el texto del contador:

```html
<p>{{ tareasPendientes }}/{{ tareas.length }} tareas</p>
```

El bloque `@else` ya garantiza que solo se muestra cuando `tareas.length > 0` (ESC-01 y ESC-02). El getter se recalcula en cada ciclo de detección de cambios de Angular, por lo que se actualiza al completar, descompletar o borrar una tarea (ESC-05, ESC-06); y al añadir, una vez corregida TAREA-01 (ESC-04).

Ficheros: `cliente/src/app/app.component.ts` y `cliente/src/app/app.component.html`.

Cubre: ESC-01, ESC-02, ESC-03, ESC-04 (con TAREA-01 aplicada), ESC-05, ESC-06.

Tests: unitarios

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
