---
type: plan
title: Tareas del placeholder del campo de tarea nueva
description: Un paso para añadir el atributo placeholder al campo de texto de la tarea nueva en el cliente Angular.
---

# Tareas del placeholder del campo de tarea nueva

Poner un `placeholder` y un `aria-label` al campo donde se escribe una tarea nueva, en el cliente Angular. El servidor no cambia.

## Intención

Hoy el campo está vacío y no dice nada: quien llega no sabe qué escribir. El issue pide solo un `placeholder`, así que basta una tarea pequeña. El texto exacto lo decidió la persona (D-01): «Escribe una tarea nueva». En la revisión de cierre la persona pidió además un `aria-label` con el mismo texto, para que los lectores de pantalla anuncien el campo (C-02).

## Contexto

La plantilla del componente raíz es `cliente/src/app/app.component.html`. El campo es `<input [(ngModel)]="textoNuevaTarea" />` (línea 3), justo encima del `<div>{{ mensajeError }}</div>` y del botón «Añadir tarea». Los tests del componente están en `cliente/src/app/app.component.spec.ts`.

En la plantilla hay otro `<input>`, el `checkbox` de cada tarea de la lista: no es el de este issue.

## Tareas

### TAREA-01 · Añadir el `placeholder` al campo de tarea nueva

En `cliente/src/app/app.component.html`, añadir al `<input [(ngModel)]="textoNuevaTarea" />` el atributo `placeholder="Escribe una tarea nueva"`, con ese texto tal cual (mayúscula inicial, sin punto). No se toca el `ngModel`, ni el botón «Añadir tarea», ni el `checkbox` de las tareas, ni nada más de la plantilla ni del componente.

Tests: unitarios (en el cliente: que el campo de la tarea nueva, el `<input>` que no es `checkbox`, lleva el atributo `placeholder` con el texto «Escribe una tarea nueva»).

### TAREA-02 · Añadir el `aria-label` al campo de tarea nueva

En `cliente/src/app/app.component.html`, añadir al mismo `<input [(ngModel)]="textoNuevaTarea" ... />` el atributo `aria-label="Escribe una tarea nueva"`, con el mismo texto que el `placeholder` (mayúscula inicial, sin punto). No se toca el `placeholder` ni el `ngModel`, ni el botón «Añadir tarea», ni el `checkbox` de las tareas, ni nada más.

Tests: unitarios (en el cliente: que el campo de la tarea nueva, el `<input>` que no es `checkbox`, lleva el atributo `aria-label` con el texto «Escribe una tarea nueva», y que los `checkbox` no lo llevan con ese texto).

## Decisiones

Ninguna.

## Documentación

Ninguna (la wiki no documenta el cliente).

## Dudas

Ninguna (D-01, el texto del placeholder, ya está resuelta).

## Descartado

Nada.

## Fuera de alcance

- Cambiar el botón «Añadir tarea» (lo dice el issue).
- El servidor.
- Los estilos del campo.
