---
type: plan
title: Tareas del cambio del título de la lista a «Mi lista de tareas (Pruebas)»
description: Un paso para que el título <h1> de la página de la lista de tareas del cliente Angular diga «Mi lista de tareas (Pruebas)» en vez de «Mi lista de tareas».
---

# Tareas del cambio del título de la lista a «Mi lista de tareas (Pruebas)»

Cambiar el texto del título de la aplicación, de «Mi lista de tareas» a «Mi lista de tareas (Pruebas)», en el cliente Angular. El servidor no cambia.

## Intención

La persona quiere que el título de la aplicación, que hoy es «Mi lista de tareas», pase a decir «Mi lista de tareas (Pruebas)». Lo que se busca es otro texto en ese título: quien abra la lista debe ver «Mi lista de tareas (Pruebas)» arriba del todo. Nada más de la aplicación cambia.

## Contexto

- El título con el texto «Mi lista de tareas» es el `<h1>` de la primera línea de `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html`, la página de la lista (`/tareas`). Lo puso el issue 88 (`agents_plans/88-cambiar-el-titulo-de-la-pagina-principal/tareas.md`), que dejó sin cambiar el `<h1>` del inicio («Aplicación educativa de lista de tareas»), el enlace «Lista de tareas» del inicio y el `<title>` de la pestaña («Cliente»). Esas decisiones siguen valiendo.
- El título del issue dice «Prueba de lista tareas» y la descripción dice «Mi lista de tareas (Pruebas)»: ver Decisiones.
- **Caerán varios tests de hoy**, y es lo esperado. En `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.spec.ts`, el bloque «Issue 88 · TAREA-01» espera el texto exacto «Mi lista de tareas» en dos casos: «el `<h1>` tiene el texto exacto…» y «el primer elemento de la plantilla es el `<h1>`…». Los demás casos de ese bloque y del bloque «Issue 14 · TAREA-01» (es el primer elemento, solo hay uno, lo sigue el `<p>` del estado) siguen valiendo. Ninguna tarea toca los tests: los actualiza la fase Creando tests o Depurando.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · El `<h1>` de la lista dice «Mi lista de tareas (Pruebas)»

En `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html`, cambiar la primera línea `<h1>Mi lista de tareas</h1>` por `<h1>Mi lista de tareas (Pruebas)</h1>`. El texto es exactamente «Mi lista de tareas (Pruebas)», con un espacio antes del paréntesis y «Pruebas» con mayúscula y en plural. No se toca nada más de la plantilla, del componente ni de las demás páginas.

Tests: unitarios (en el cliente: el `<h1>` de la página de la lista tiene el texto exacto «Mi lista de tareas (Pruebas)», ya no «Mi lista de tareas», y sigue siendo el primer elemento y el único `<h1>`).

## Decisiones

### El texto nuevo es el de la descripción, «Mi lista de tareas (Pruebas)», no el del título del issue

**Contexto:** el título del issue dice «cambiar titulo a "Prueba de lista tareas"», y la descripción dice «cambiar el titulo de la app que ahora es "Mi lista de tareas" por el de "Mi lista de tareas (Pruebas)"». Los dos son de la persona y piden textos distintos. Se decidió con `do-factory-decidir`, en modo diseño.

**Decisión:** el `<h1>` pasa a decir exactamente «Mi lista de tareas (Pruebas)». La descripción da el texto de partida, que coincide con el código, y el de llegada, los dos entre comillas. El título del issue es un resumen que se refiere a ese mismo cambio («(Pruebas)»).

**Alternativas descartadas:**
- «Prueba de lista tareas», el texto del título del issue: no cumple lo que pide la descripción, que es el único sitio donde la persona dice el texto exacto.
- Preguntar a la persona: la descripción lo deja escrito, y el cambio es de una línea y fácil de deshacer.

**Consecuencias:** caen dos casos del bloque «Issue 88 · TAREA-01» de `tarea-listado.spec.ts` hasta que se actualicen (ver Contexto). Si la persona quería el texto del título, se corrige con otro cambio de una línea.

## Documentación

Ninguna: la wiki no describe los textos de las páginas del cliente.

## Dudas

Ninguna.

## Descartado

- Usar «Prueba de lista tareas», el texto del título del issue (ver Decisiones).

## Fuera de alcance

- El `<h1>` y el enlace «Lista de tareas» de la página de inicio, y el `<title>` de la pestaña: el issue 88 ya decidió que no son este título, y este issue no los nombra.
- Cualquier otro cambio de texto o de aspecto de la lista o del inicio.
- Actualizar los tests de `tarea-listado.spec.ts` que caen: los tests los escribe Creando tests o Depurando, no una tarea.
- El servidor.
