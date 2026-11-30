---
type: plan
title: Tareas del botón «Borrar completadas»
description: Pasos para añadir el botón «Borrar completadas» al cliente Angular.
---

# Tareas del botón «Borrar completadas»

Añadir al cliente Angular un botón que borra de golpe todas las tareas completadas, sin tocar el servidor.

## Intención

El usuario puede limpiar de una vez las tareas terminadas sin pulsar «Borrar» una a una.

## Contexto

El cliente es un componente Angular único (`app.component.ts` / `app.component.html`). El endpoint `DELETE /tareas/{id}` ya existe; el método `borrarTarea()` ya lo llama y quita la tarea del array local al recibir 204. Solo hay que añadir la lógica de borrado múltiple y el botón en la plantilla.

## Tareas

### TAREA-01 · Getter `hayCompletadas` y método `borrarCompletadas()` en AppComponent

Añadir en `cliente/src/app/app.component.ts`:

```typescript
get hayCompletadas(): boolean {
  return this.tareas.some(t => t.completada);
}

borrarCompletadas() {
  this.tareas.filter(t => t.completada).forEach(t => this.borrarTarea(t));
}
```

`borrarTarea()` ya gestiona la petición HTTP y elimina cada tarea del array local al recibir 204; `borrarCompletadas()` solo la invoca una vez por cada completada.

Tests: unitarios

### TAREA-02 · Botón «Borrar completadas» en la plantilla

Añadir en `cliente/src/app/app.component.html`, dentro del bloque `@else`, justo antes de la `<ul>`:

```html
<button (click)="borrarCompletadas()" [disabled]="!hayCompletadas">Borrar completadas</button>
```

El bloque `@else` ya garantiza que el botón solo aparece cuando hay tareas. `[disabled]="!hayCompletadas"` lo desactiva cuando ninguna está completada.

Tests: unitarios

## Decisiones

Ninguna candidata a ADR.

## Documentación

La wiki no tiene sección de cliente. No hay páginas que cambien.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

Lo que dice el issue: deshacer el borrado y cambios en el servidor.
