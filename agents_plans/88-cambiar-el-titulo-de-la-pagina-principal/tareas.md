---
type: plan
title: Tareas del cambio del título principal a «Mi lista de tareas»
description: Un paso para que el título <h1> de la página de la lista de tareas del cliente Angular diga «Mi lista de tareas» en vez de «Lista de tareas».
---

# Tareas del cambio del título principal a «Mi lista de tareas»

Cambiar el texto del título principal de la aplicación, de «Lista de tareas» a «Mi lista de tareas», en el cliente Angular. El servidor no cambia.

## Intención

El issue pide que el título principal deje de ser «Lista de tareas» y pase a ser «Mi lista de tareas». Lo único que se quiere es otro texto en ese título: quien abra la lista debe ver «Mi lista de tareas» arriba del todo, y nada más de la aplicación cambia.

## Contexto

- El único título (encabezado) de la aplicación cuyo texto es «Lista de tareas» es el `<h1>` de la primera línea de `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html`, la página de la lista (`/tareas`). Lo puso el issue 14, cuando la lista era la única página de la aplicación.
- La página de inicio (`/`, `cliente/src/app/shared/common/inicio/inicio.html`) tiene como título el `<h1>` «Aplicación educativa de lista de tareas» (issue 23). Su texto «Lista de tareas» es el de un enlace `<a routerLink="/tareas">`, no un título.
- El `<title>` de la pestaña (`cliente/src/index.html`) dice «Cliente», no «Lista de tareas».
- **Un test de hoy caerá**, y es lo esperado: en `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.spec.ts`, el bloque «Issue 14 · TAREA-01», el caso «el `<h1>` tiene el texto exacto «Lista de tareas»». Los demás casos de ese bloque (es el primer elemento, solo hay uno, lo sigue el `<p>` del estado) siguen valiendo. Los tests que miran el enlace «Lista de tareas» del inicio (`inicio.spec.ts`, `app.routes.spec.ts`) no cambian. Ninguna tarea toca los tests: los actualiza la fase Creando tests o Depurando.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · El `<h1>` de la lista dice «Mi lista de tareas»

En `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html`, cambiar la primera línea `<h1>Lista de tareas</h1>` por `<h1>Mi lista de tareas</h1>`. El texto es exactamente «Mi lista de tareas». No se toca nada más de la plantilla, del componente ni de las demás páginas.

Tests: unitarios (en el cliente: el `<h1>` de la página de la lista tiene el texto exacto «Mi lista de tareas», sigue siendo el primer elemento y el único `<h1>`; el enlace de la página de inicio sigue diciendo «Lista de tareas»).

## Decisiones

### El título que cambia es el `<h1>` de la página de la lista; el enlace del inicio se queda igual

**Contexto:** el issue habla del «título principal» de la «página principal» y lo identifica por su texto, «Lista de tareas». Hoy la página que se abre al entrar es la de inicio, pero su título es «Aplicación educativa de lista de tareas»; el único título con el texto «Lista de tareas» es el `<h1>` de la lista, que era la página principal cuando se puso (issue 14).

**Decisión:** se cambia el texto del `<h1>` de `tarea-listado.html` a «Mi lista de tareas». El enlace «Lista de tareas» del inicio, el `<h1>` del inicio y el `<title>` de la pestaña no cambian.

**Alternativas descartadas:**
- Cambiar el `<h1>` del inicio: su texto no es «Lista de tareas», y el issue dice qué texto se sustituye.
- Cambiar también el texto del enlace del inicio: es un enlace, no un título, y lleva a la lista; el issue no lo pide.
- Cambiar el `<title>` de `index.html`: dice «Cliente», no «Lista de tareas».

**Consecuencias:** cae un caso de `tarea-listado.spec.ts` hasta que se actualice (ver Contexto). El texto del enlace del inicio y el del título de la lista dejan de coincidir.

## Documentación

Ninguna: la wiki no describe los textos de las páginas del cliente.

## Dudas

Ninguna.

## Descartado

- Las alternativas de Decisiones: cambiar el título del inicio, el texto del enlace del inicio o el `<title>` de la pestaña.

## Fuera de alcance

- Cualquier otro cambio de texto o de aspecto de la lista o del inicio.
- Actualizar el test de `tarea-listado.spec.ts` que cae: los tests los escribe Creando tests o Depurando, no una tarea.
- El servidor.
