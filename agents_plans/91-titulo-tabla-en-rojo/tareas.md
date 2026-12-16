---
type: plan
title: Tareas de la cabecera de la tabla de tareas en rojo
description: Un paso para que la cabecera de columnas de la lista de la página /tareas («Hecha · Tarea · Acciones») tenga el fondo rojo #ff0000 en vez del azul, con el texto blanco.
---

# Tareas de la cabecera de la tabla de tareas en rojo

Poner en rojo `#ff0000` el fondo de la cabecera de la tabla de tareas de la página `/tareas`, la fila «Hecha · Tarea · Acciones», en vez del azul que tiene desde el issue 90. Solo cambia ese color; el texto sigue blanco y nada más cambia.

## Intención

La persona quiere que «el título de la tabla de las tareas» sea rojo `#ff0000`. En D-01 (`dudas.md`) ha dicho qué es: la cabecera de columnas de la tabla, con el fondo rojo en vez del azul y el texto blanco. Lo que se busca es que esa fila se vea roja; no un rediseño de la tabla ni de la página.

## Contexto

- **La cabecera** es el `<div class="tareas-cabecera">` con tres `<span>` («Hecha», «Tarea», «Acciones») de `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html`, que solo aparece cuando hay tareas. La añadió el issue 90 (`agents_plans/90-nuevo-estilo-de-lista-de-tareas/tareas.md`, TAREA-01), y sus Decisiones siguen valiendo: la lista sigue siendo `<ul>`/`<li>` y la cabecera es un hermano aparte.
- **Su estilo** está en `tarea-listado.scss`: `.tareas-cabecera` tiene `background: $tabla-azul` (`$tabla-azul: #6178e6`), `color: #fff`, negrita y líneas blancas semitransparentes entre columnas (`border-left-color: rgba(255, 255, 255, 0.25)`). `$tabla-azul` solo se usa ahí.
- **Los tests de hoy** (`tarea-listado-tabla.spec.ts`) comprueban la cabecera por su marcado y sus textos, no por su color: no se rompen.
- Un precedente de comprobar un color en un test unitario es el issue 23 (`agents_plans/23-anade-un-titulo-a-la-pagina-principal-y-que-sea-en-rojo/tareas.md`): el color calculado del elemento, `rgb(255, 0, 0)`.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md` y el skill `do-software-factory-build`.

## Tareas

### TAREA-01 · La cabecera de la tabla de tareas con el fondo rojo #ff0000

En `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.scss`:

- El fondo de `.tareas-cabecera` pasa a ser `#ff0000` en vez de `#6178e6`. La variable `$tabla-azul` se sustituye por una con un nombre que diga lo que es (por ejemplo `$tabla-cabecera-fondo: #ff0000`), porque con el valor rojo el nombre «azul» engañaría; si no queda ningún uso de `$tabla-azul`, se quita.
- El texto de la cabecera sigue blanco (`#fff`) y en negrita, y las líneas entre columnas siguen blancas semitransparentes.
- No se toca nada más: ni el marcado (`tarea-listado.html`), ni el componente (`tarea-listado.ts`), ni el resto de colores de la tabla (filas en cebra, líneas, texto), ni el `<h1>` de la página, ni los estilos globales.

Tests: unitarios (en el cliente: con tareas, el color de fondo calculado de `.tareas-cabecera` es rojo, `rgb(255, 0, 0)`, y el color calculado de su texto sigue siendo blanco, `rgb(255, 255, 255)`; el `<h1>` de la página no se vuelve rojo; lo que ya se probaba de la cabecera y de la página sigue igual)

## Decisiones

### «El título de la tabla» es la cabecera de columnas, y lo que va en rojo es su fondo

**Contexto:** el issue dice «el titulo de la tabla de los tareas que sea en rojo #ff0000». En la página `/tareas` valían dos lecturas: la cabecera de columnas de la tabla («Hecha · Tarea · Acciones», con fondo azul y texto blanco) o el `<h1>` «Mi lista de tareas (Pruebas)». `do-factory-decidir` no pudo elegir y la duda fue a la persona (D-01 en `dudas.md`).

**Decisión:** la persona eligió la cabecera de la tabla: su fondo pasa de `#6178e6` a `#ff0000` y el texto sigue blanco.

**Alternativas descartadas:**
- El `<h1>` de la página con el texto en rojo: no lo eligió la persona; el `<h1>` es el título de la página, no de la tabla.
- El texto de la cabecera en rojo sobre el fondo azul: el rojo sobre `#6178e6` casi no se lee y habría que inventar otro fondo.

**Consecuencias:** la cabecera deja de ser azul como en la imagen del issue 90; el resto del aspecto de tabla se queda igual. Es un cambio de un color en `tarea-listado.scss`, fácil de deshacer.

## Documentación

Ninguna: la wiki no describe el aspecto ni los colores de las páginas del cliente.

## Dudas

Ninguna (D-01, resuelta, en `dudas.md`).

## Descartado

- Poner en rojo el `<h1>` de la página o el texto de la cabecera (ver Decisiones).

## Fuera de alcance

- El resto del aspecto de la tabla (filas, líneas, texto, sombra) y del resto de la página.
- Los estilos globales y el sistema de diseño (`src/styles/`, tokens `--mlt-sys-*`).
- El servidor.
