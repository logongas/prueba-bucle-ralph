---
type: plan
title: Tareas del subtítulo gris de la página de inicio
description: Un paso para poner en la página de inicio del cliente Angular, debajo del título, el subtítulo «Prueba 20261206-075140» en gris.
---

# Tareas del subtítulo gris de la página de inicio

Poner debajo del título de la página principal del cliente Angular, la de inicio (`/`), el subtítulo «Prueba 20261206-075140» en gris. El servidor no cambia.

## Intención

El issue pide que, debajo del título de la página principal, se vea el subtítulo «Prueba 20261206-075140» en gris. Lo que importa es que quien abra la aplicación vea, en este orden, el título rojo de siempre, el subtítulo en gris y el enlace a la lista, que sigue igual. Nada más de la página ni de la lista cambia.

## Contexto

- La página principal es `Inicio` (ruta `''` de `cliente/src/app/app.routes.ts`), en `cliente/src/app/shared/common/inicio/`. Hoy:
  - `inicio.html`: `<h1>Aplicación educativa de lista de tareas</h1>` y debajo `<a routerLink="/tareas">Lista de tareas</a>`.
  - `inicio.scss`: `h1 { color: red; }`.
  - `inicio.ts`: `imports: [RouterLink]`, `templateUrl: './inicio.html'`, `styleUrl: './inicio.scss'`.
- El título y su rojo los puso el issue 23 (`agents_plans/23-anade-un-titulo-a-la-pagina-principal-y-que-sea-en-rojo/tareas.md`): eligió un color con nombre de CSS (`red`) en el `.scss` del componente porque el issue decía «rojo» sin más. Sus Decisiones siguen valiendo.
- Los estilos de cada componente van en su `.scss` (`agents_wiki/cliente/arquitectura.md`, «Nombres y selectores»). Los tokens `--mlt-sys-*` del sistema de diseño (como `--mlt-sys-color-gris-1`) todavía no tienen valor en el cliente («Estilos globales»).
- **Un test de hoy caerá**, y es lo esperado: en `cliente/src/app/shared/common/inicio/inicio.spec.ts`, «no hay más elementos que el título y el enlace, en ese orden» exige que los elementos sean exactamente `['H1', 'A']`. Lo comprobaba el issue 23 y con el subtítulo deja de valer. Ninguna tarea lo cambia: lo actualizará la fase Creando tests o Depurando. Los demás casos de `inicio.spec.ts` (texto, posición y color del `<h1>`, texto y destino del enlace) siguen valiendo.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · Subtítulo gris en la página de inicio

- En `cliente/src/app/shared/common/inicio/inicio.html`, añadir entre el `<h1>` y el enlace un `<p>Prueba 20261206-075140</p>`. El `<h1>` y el enlace se quedan igual.
- En `cliente/src/app/shared/common/inicio/inicio.scss`, añadir `p { color: gray; }` sin tocar la regla del `h1`.
- `inicio.ts` no cambia.

Tests: unitarios (en el cliente: la página de inicio tiene un único `<p>` con el texto exacto «Prueba 20261206-075140», que va después del `<h1>` y antes del enlace y cuyo color calculado es gris, `rgb(128, 128, 128)`; el `<h1>` sigue con su texto y en rojo, y el enlace sigue diciendo «Lista de tareas» y apuntando a `/tareas`; los únicos elementos son `H1`, `P` y `A`, en ese orden).

## Decisiones

### El subtítulo es un `<p>` entre el `<h1>` y el enlace, gris con `color: gray` en `inicio.scss`

**Contexto:** el issue pide el subtítulo «Prueba 20261206-075140» en gris debajo del título, y no dice qué elemento ni qué gris. Lo resolvió `do-factory-decidir` (modo diseño, clasificador: clara).

**Decisión:**
- El subtítulo es un `<p>` con el texto exacto, justo después del `<h1>` y antes del enlace.
- El gris es `color: gray` (`rgb(128, 128, 128)`) en una regla `p` del `inicio.scss` del componente, como el `red` del título (issue 23). Al ser un estilo del componente, solo afecta al inicio.

**Alternativas descartadas:**
- Un `<h2>`: un subtítulo no abre una sección; la especificación de HTML recomienda un párrafo para los subtítulos.
- Un `<hgroup>` con el `<h1>` y el `<p>`: cambia el marcado del título sin que nada lo pida.
- Un gris en hexadecimal (`#666`...): el issue no da ningún valor, y el issue 23 usó un color con nombre.
- El token `--mlt-sys-color-gris-1`: todavía no tiene valor en el cliente, y el texto no saldría gris.
- Estilo en línea o una regla global en `src/styles.scss`: no es como se ponen los estilos en el cliente.

**Consecuencias:** el caso de `inicio.spec.ts` que exige que los únicos elementos sean `H1` y `A` cae hasta que se actualice (ver Contexto). Si la página de inicio tiene más `<p>` algún día, la regla `p` del `inicio.scss` los pondría grises: habría que darle una clase al subtítulo.

## Documentación

Ninguna: la wiki no describe el contenido de la página de inicio, y `agents_wiki/cliente/arquitectura.md` ya dice que los estilos de cada componente van en su `.scss`.

## Dudas

Ninguna.

## Descartado

- Las alternativas de Decisiones: `<h2>`, `<hgroup>`, un gris en hexadecimal, el token `--mlt-sys-color-gris-1` y el estilo en línea o global.

## Fuera de alcance

- Cualquier otro cambio de aspecto de la página de inicio o de la lista (el título sigue rojo y el enlace igual).
- El título de la pestaña del navegador (`<title>` de `index.html`).
- Actualizar el caso de `inicio.spec.ts` que cae: los tests los escribe Creando tests o Depurando, no una tarea.
- El servidor.
