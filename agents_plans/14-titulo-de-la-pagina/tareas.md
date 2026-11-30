---
type: plan
title: Tareas del título de la página
description: Un paso para añadir el título «Lista de tareas» al principio de la plantilla del cliente Angular.
---

# Tareas del título de la página

Mostrar un `<h1>` con el texto «Lista de tareas» arriba del todo de la página, en el cliente Angular. El servidor no cambia.

## Intención

El issue pide solo un título visible, como primer elemento de la plantilla. Una sola tarea pequeña basta.

## Contexto

La plantilla del componente raíz es `cliente/src/app/app.component.html`. Su primer elemento es hoy `<p>{{ estadoServidor }}</p>`; el título va justo encima. Los tests del componente están en `cliente/src/app/app.component.spec.ts`.

## Tareas

### TAREA-01 · Añadir el `<h1>` «Lista de tareas»

En `cliente/src/app/app.component.html`, añadir como primera línea `<h1>Lista de tareas</h1>`, encima de `<p>{{ estadoServidor }}</p>`. El texto es exactamente «Lista de tareas». No se toca nada más de la plantilla ni del componente.

Tests: unitarios (en el cliente: que el `<h1>` se muestra con ese texto y es el primer elemento de la plantilla).

## Decisiones

Ninguna.

## Documentación

Ninguna (la wiki no documenta el cliente).

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- Los estilos del título.
- El servidor.
