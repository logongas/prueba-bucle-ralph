---
type: plan
title: Tareas del nuevo estilo de la lista de tareas
description: Un paso para que la lista de la página /tareas del cliente Angular tenga el aspecto de la tabla de la imagen del issue (tarjeta, cabecera azul, filas en cebra), sin cambiar su comportamiento ni su marcado de lista.
---

# Tareas del nuevo estilo de la lista de tareas

Dar a la lista de tareas de la página `/tareas` el aspecto de la tabla de la imagen del issue: una tarjeta blanca con una cabecera azul de columnas y filas alternas. Solo cambia el aspecto de la lista en el cliente; el servidor y el comportamiento no cambian.

## Intención

La persona quiere que la lista de tareas **se vea** como la tabla de la imagen (https://ovdivi.com/wp-content/uploads/2023/04/crear-tablas-avanzadas-divi-sin-plugins_ov-divi.jpg) y dice expresamente que la imagen «tiene más cosas» y que lo que pide es «ese aspecto visualmente». Lo que se busca es el parecido visual de la lista; no funciones nuevas ni un rediseño del resto de la página. Añadir, completar, borrar y los contadores tienen que seguir funcionando igual.

## Contexto

- **La imagen** es una tabla de contactos (Nombre, Email, Teléfono, Dirección): una tarjeta blanca con las esquinas redondeadas y una sombra suave, sobre un fondo gris azulado muy claro; una fila de cabecera azul (≈ `#6178E6`) con el texto blanco en negrita; filas alternas blancas y gris muy claro (≈ `#F5F6FA`); líneas finas grises (≈ `#E3E6EF`) entre filas y entre columnas; la primera columna de datos en negrita; texto gris azulado oscuro (≈ `#2B3445`). Tiene también un buscador, flechas de ordenar en la cabecera y una paginación con «Mostrando 1 de 6 de 12 Resultados»: eso no se hace (ver Fuera de alcance).
- **La lista hoy** está en `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html`, dentro del `@else` de `tareas.length === 0`: el `<p>` «N/M tareas», el botón «Borrar completadas», un `<ul>` con un `<li class="tarea">` por tarea (checkbox, `<span class="tarea-texto" [class.completada]>` y botón «Borrar»), y detrás el `<p>` «N pendientes» y el `<p>` «Llevas N completadas». Sus estilos, en `tarea-listado.scss`, son solo `.completada` (tachado) y `.tarea-texto` (`font-weight: 500`).
- **Lo que fijan los tests de hoy sobre el marcado**, y que no debe romperse:
  - `tarea-listado.spec.ts`: hay un solo `<ul>` y su `nextElementSibling` es el `<p>` «N pendientes» (por eso el `<ul>` **no se puede envolver** en otro elemento); el `<h1>` es el primer elemento y lo sigue el `<p>` del estado; el botón «Borrar completadas» se busca por su texto.
  - `tarea-listado-resumen.spec.ts`: el `<ul>` va antes de «Llevas N completadas», y con tres tareas hay exactamente tres `<li>` (por eso la cabecera **no puede ser un `<li>`**).
- No hay sistema de diseño en el cliente: los tokens `--mlt-sys-*` no tienen valor y el tema `azure-blue.css` no pinta nada (`agents_wiki/cliente/arquitectura.md`, «Estilos globales», y ADR-02 de `agents_wiki/cliente/ADR.md`). Los estilos de un componente van en su `.scss`.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md` y el skill `do-software-factory-build`.

## Tareas

### TAREA-01 · La lista de tareas con aspecto de tabla: tarjeta, cabecera azul y filas en cebra

En `cliente/src/app/features/tarea/paginas/tarea-listado/`:

- **`tarea-listado.html`**: justo antes del `<ul>`, y solo cuando hay tareas (dentro del mismo `@else`), un `<div class="tareas-cabecera">` con tres `<span>`: «Hecha», «Tarea» y «Acciones», en ese orden. Al `<ul>` se le pone la clase `tareas-tabla`. El `<ul>` no se envuelve en nada, la cabecera no es un `<li>` y no se cambia nada más del marcado: ni el orden de los demás elementos, ni los textos, ni los `<li class="tarea">` con su checkbox, su `.tarea-texto` y su botón «Borrar».
- **`tarea-listado.scss`**: la cabecera y el `<ul>` se ven como una sola tarjeta de tabla, con los colores de la imagen (ver Contexto) puestos como valores literales:
  - Cabecera y cada `li.tarea` con las mismas tres columnas (CSS grid: una estrecha para el checkbox, la del texto que ocupa el resto y una ajustada al botón), con relleno interior y líneas finas grises entre columnas.
  - Cabecera: fondo azul, texto blanco en negrita, esquinas superiores redondeadas.
  - `ul.tareas-tabla`: sin viñetas, sin márgenes ni relleno propios, fondo blanco, esquinas inferiores redondeadas; cabecera y lista con la misma anchura (la del contenedor, con un máximo razonable) y una sombra suave que las envuelve como una tarjeta (sin hueco entre las dos).
  - Filas: alternas blanco y gris muy claro (`:nth-child(even)`), con una línea fina gris entre filas.
  - `.tarea-texto`: la columna destacada, en negrita (como la primera columna de la imagen) y en el color de texto oscuro. `.completada` sigue tachando el texto.
- No se tocan el componente (`tarea-listado.ts`), el resto de la página (título, estado, campo y botón de añadir, «Borrar completadas», contadores), los estilos globales ni otras páginas.

Tests: unitarios (en el cliente: con tareas, hay un `.tareas-cabecera` justo antes del único `<ul>` con los textos «Hecha», «Tarea» y «Acciones» en ese orden; el `<ul>` tiene la clase `tareas-tabla` y un `<li class="tarea">` por tarea, sin contar la cabecera; sin tareas («No hay tareas») no hay cabecera; lo que ya se probaba de la página sigue igual)

## Decisiones

### La lista sigue siendo `<ul>`/`<li>` con aspecto de tabla por CSS, con una cabecera aparte «Hecha · Tarea · Acciones», y solo cambia la lista

**Contexto:** el issue pide que la lista «se parezca» a una imagen que es una tabla, y dice que solo importa el aspecto. Había que decidir el marcado (`<table>` o la lista de hoy), si lleva cabecera y con qué textos, qué partes de la imagen no se hacen y si cambia el resto de la página. Se decidió con `do-factory-decidir`, en modo diseño (el juez clasificador lo vio claro).

**Decisión:**
- Se mantiene `<ul>`/`<li class="tarea">` y se le da aspecto de tabla solo con CSS.
- Se añade una cabecera azul con «Hecha», «Tarea» y «Acciones» (las tres columnas que ya tiene cada fila: checkbox, texto y botón), en un `<div>` hermano justo antes del `<ul>`, no en un `<li>`.
- La columna «Tarea» va en negrita, como la primera columna de la imagen.
- Buscador, ordenación, paginación y «Mostrando…» no se hacen.
- Solo cambia la lista (cabecera y filas, en su tarjeta); el resto de la página se queda como está.

**Alternativas descartadas:**
- Un `<table>` real con `<thead>`/`<tbody>`: cambia el marcado sin que el issue lo pida (solo pide aspecto) y rompe los tests que buscan el `<ul>` y cuentan los `<li>`. El mismo aspecto se consigue con CSS.
- La cabecera como primer `<li>`: con tres tareas habría cuatro `<li>`, y los tests y el significado de la lista cuentan uno por tarea.
- Envolver cabecera y `<ul>` en un `<div>` tarjeta: el `<p>` «N pendientes» dejaría de ser el hermano siguiente del `<ul>`, que es lo que fija un test de hoy. La tarjeta se consigue estilando juntos los dos hermanos.
- Sin cabecera: la cabecera azul es el rasgo más visible de la imagen; sin ella no se parece.
- Cambiar también el fondo de la página, el campo de añadir y los botones: el issue habla de «la lista de tareas», y sin sistema de diseño sería un rediseño que nadie ha pedido.

**Consecuencias:** los tests de hoy siguen valiendo. La cabecera es texto fijo, sin ordenación. Si llega el sistema de diseño, los colores literales de `tarea-listado.scss` pasarán a sus tokens.

## Documentación

Ninguna: la wiki no describe el aspecto ni el marcado de las páginas del cliente, y no cambia ninguna regla de estilos globales.

## Dudas

Ninguna.

## Descartado

- Un `<table>` real, la cabecera como `<li>` y envolver el `<ul>` en una tarjeta (ver Decisiones).

## Fuera de alcance

- El buscador, la ordenación por columnas (y sus flechas), la paginación y el texto «Mostrando … Resultados» de la imagen: el issue dice que la imagen «tiene más cosas» y pide solo el aspecto.
- El resto de la página de la lista (título, estado del servidor, campo y botones de añadir y de «Borrar completadas», contadores, fondo) y la página de inicio.
- Los estilos globales y el sistema de diseño (`src/styles/`, tokens `--mlt-sys-*`).
- El servidor.
