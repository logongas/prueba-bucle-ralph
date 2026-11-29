---
type: plan
title: Tareas para cambiar el texto del botón de añadir
description: Paso a paso para cambiar «Añadir» a «Añadir tarea» en la plantilla del cliente Angular.
---

# Tareas para cambiar el texto del botón de añadir

Cambiar el texto del botón que añade una tarea en el cliente Angular de «Añadir» a «Añadir tarea», sin modificar su comportamiento ni ningún otro elemento.

## Intención

El issue pide un único cambio de texto en la interfaz. Una sola tarea pequeña basta.

## Contexto

El cliente es una aplicación Angular. La plantilla del componente raíz (`AppComponent`) contiene el botón en la línea 4 de `cliente/src/app/app.component.html`:

```html
<button (click)="anadirTarea()">Añadir</button>
```

Solo cambia el texto visible; el evento `(click)` y el método que llama se quedan igual.

La wiki del proyecto no tiene sección de cliente; solo documenta el servidor.

## Tareas

### TAREA-01 · Cambiar el texto del botón en la plantilla

En `cliente/src/app/app.component.html`, sustituir `Añadir` por `Añadir tarea` en el contenido del `<button>` que llama a `anadirTarea()`. No tocar el evento, ni el botón «Borrar», ni ningún otro texto.

Tests: no

## Decisiones

Ninguna.

## Documentación

Ninguna (no existe página de wiki para el cliente).

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- El botón «Borrar» y cualquier otro texto de la interfaz.
- Tests unitarios del cliente.
