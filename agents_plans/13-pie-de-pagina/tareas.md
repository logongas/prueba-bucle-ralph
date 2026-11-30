---
type: plan
title: Tareas del pie de página
description: Pasos para añadir un pie de página con un texto fijo al cliente Angular.
---

# Tareas del pie de página

Añadir al cliente Angular un pie de página con un texto fijo, debajo de la lista, sin tocar el servidor.

## Intención

Que la página muestre siempre, al final, el nombre de la aplicación.

## Contexto

El cliente es un componente Angular único (`cliente/src/app/app.component.html`). La plantilla acaba con un `@if (tareas.length === 0) { ... } @else { ... }`: la lista (`<ul>`) solo está en el `@else`. El pie va **fuera** de ese bloque, al final de la plantilla, para que se vea con la lista vacía y con tareas. Es un texto fijo: no depende del estado ni de la API. El texto exacto lo decide la persona (D-01 en `dudas.md`).

## Tareas

### TAREA-01 · Pie de página en la plantilla

Añadir al final de `cliente/src/app/app.component.html`, después del bloque `@if/@else`:

```html
<footer>TEXTO DEL PIE (D-01)</footer>
```

`TEXTO DEL PIE` es el texto que fije la persona en D-01: hasta entonces, esta tarea no se implementa. Solo texto: sin enlaces ni iconos. Sin cambios en `app.component.ts`.

Tests: unitarios

## Decisiones

- **El pie va fuera del `@if/@else`.** Contexto: el issue pide un pie fijo «debajo de la lista». Decisión: etiqueta `<footer>` al final de la plantilla, siempre visible. Descartado: ponerlo dentro del `@else`, porque desaparecería con la lista vacía. Consecuencias: se ve siempre.

Ninguna candidata a ADR.

## Documentación

La wiki no tiene sección de cliente. No hay páginas que cambien.

## Dudas

D-01 abierta en `dudas.md`: el texto exacto del pie.

## Descartado

Nada.

## Fuera de alcance

Lo que dice el issue: enlaces o iconos en el pie, y cambios en el servidor.
