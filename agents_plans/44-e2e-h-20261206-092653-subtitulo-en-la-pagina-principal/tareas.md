---
type: plan
title: Tareas del segundo subtítulo gris de la página de inicio
description: Un paso para añadir en la página de inicio del cliente Angular, debajo del título y del subtítulo que ya hay, el subtítulo «Prueba 20261206-092653» en gris.
---

# Tareas del segundo subtítulo gris de la página de inicio

Añadir debajo del título de la página principal del cliente Angular, la de inicio (`/`), el subtítulo «Prueba 20261206-092653» en gris, sin quitar ni mover el subtítulo que ya tiene. El servidor no cambia.

## Intención

El issue pide que, debajo del título de la página principal, se vea el subtítulo «Prueba 20261206-092653» en gris. Lo que importa es que quien abra la aplicación vea ese texto en gris bajo el título, y que todo lo que ya había (el título rojo, el subtítulo gris «Prueba 20261206-075140» y el enlace a la lista) siga igual y en su sitio.

## Contexto

- El issue pide un plan `task.md`. No es ninguno de los planes posibles (`prd.md`, `spec.md`, `diseno.md`, `tareas.md`), y la plantilla del issue (`.github/ISSUE_TEMPLATE/fabrica.yml`) solo ofrece esos cuatro. Se ha leído como `tareas.md` (ver Decisiones).
- La página principal es `Inicio` (ruta `''` de `cliente/src/app/app.routes.ts`), en `cliente/src/app/shared/common/inicio/`. Hoy:
  - `inicio.html`: `<h1>Aplicación educativa de lista de tareas</h1>`, debajo `<p>Prueba 20261206-075140</p>` y debajo `<a routerLink="/tareas">Lista de tareas</a>`.
  - `inicio.scss`: `h1 { color: red; }` y `p { color: gray; }`.
  - `inicio.ts`: `imports: [RouterLink]`, `templateUrl: './inicio.html'`, `styleUrl: './inicio.scss'`.
- El título rojo lo puso el issue 23 y el subtítulo gris «Prueba 20261206-075140», el issue 31 (`agents_plans/31-e2e-h-20261206-075140-subtitulo-en-la-pagina-principal/tareas.md`), que pidió lo mismo con otro texto. Sus Decisiones siguen valiendo: el subtítulo es un `<p>` y el gris es `color: gray` en la regla `p` de `inicio.scss`. Esa regla ya pone gris cualquier `<p>` del inicio, así que el nuevo no necesita CSS.
- **Dos casos de hoy caerán**, y es lo esperado: en `cliente/src/app/shared/common/inicio/inicio.spec.ts`, «los únicos elementos son el título, el subtítulo y el enlace, en ese orden» (exige `['H1', 'P', 'A']`) y «hay un único `<p>` con el texto exacto «Prueba 20261206-075140»» (exige un solo `<p>`). Ninguna tarea los cambia: los actualizará la fase Creando tests o Depurando. Los demás casos (título, subtítulo del 31 tras el título y antes del enlace, colores, enlace) siguen valiendo: `querySelector('p')` sigue dando el del 31, que es el primero.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · Segundo subtítulo gris en la página de inicio

- En `cliente/src/app/shared/common/inicio/inicio.html`, añadir `<p>Prueba 20261206-092653</p>` después del `<p>Prueba 20261206-075140</p>` y antes del enlace. El `<h1>`, el `<p>` del issue 31 y el enlace se quedan igual.
- `inicio.scss` e `inicio.ts` no cambian: la regla `p { color: gray; }` ya lo pone gris.

Tests: unitarios (en el cliente: la página de inicio tiene un `<p>` con el texto exacto «Prueba 20261206-092653», que va después del `<h1>` y del `<p>` «Prueba 20261206-075140» y antes del enlace, y cuyo color calculado es gris, `rgb(128, 128, 128)`; el `<p>` «Prueba 20261206-075140» sigue justo después del `<h1>` y en gris; el `<h1>` sigue con su texto y en rojo, y el enlace sigue diciendo «Lista de tareas» y apuntando a `/tareas`; los únicos elementos son `H1`, `P`, `P` y `A`, en ese orden, y hay exactamente dos `<p>`).

## Decisiones

### El plan `task.md` del issue se lee como `tareas.md`

**Contexto:** la sección `Planes` del issue marca `task.md`, que no es ninguno de los planes posibles de la fábrica. Lo resolvió `do-factory-decidir` (modo diseño, clasificador: clara).

**Decisión:** es una errata de `tareas.md` y se escribe `tareas.md`, con su formato.

**Alternativas descartadas:**
- Escribir un fichero `task.md`: es un nombre que la fábrica no admite, y las fases Implementando y Creando tests buscan las tareas en `tareas.md`.
- Pasar la duda a la persona: la plantilla del issue solo ofrece los cuatro nombres posibles y los issues parecidos (el 31) escribieron `tareas.md`; solo hay una lectura.

**Consecuencias:** si la fábrica compara los planes por nombre de fichero, puede seguir diciendo «falta task.md». Si pasa, hay que corregir la casilla del issue a `tareas.md`.

### El nuevo subtítulo se añade después del del issue 31, sin quitar ni mover el que hay

**Contexto:** el issue pide «añade debajo del título ... el subtítulo «Prueba 20261206-092653»», pero la página ya tiene debajo del título el subtítulo «Prueba 20261206-075140» del issue 31, y el issue no dice qué pasa con él. Lo resolvió `do-factory-decidir` (modo diseño: clasificador «no clara», razonadores y refutadores; quedó en pie una sola opción).

**Decisión:** se añade un `<p>Prueba 20261206-092653</p>` entre el `<p>` del issue 31 y el enlace. Orden final: título, «Prueba 20261206-075140», «Prueba 20261206-092653», enlace. Gris con la regla `p` que ya hay.

**Alternativas descartadas:**
- Cambiar el texto del `<p>` existente por el nuevo: el issue dice «añade», no «cambia», y quitaría un texto que el issue 31 puso y que nadie ha pedido quitar.
- Poner el nuevo justo debajo del título, antes del del issue 31: baja de sitio el subtítulo del 31, un cambio visible que el issue no pide.
- Darle al nuevo un elemento o una clase propios: la regla `p` ya da el gris y el issue 31 decidió que el subtítulo es un `<p>`.

**Consecuencias:** se ven dos subtítulos grises seguidos. Los casos de `inicio.spec.ts` que exigen un solo `<p>` o los elementos `H1`, `P`, `A` caen hasta que se actualicen (ver Contexto). Si la persona quería sustituir el subtítulo, basta con quitar el `<p>` del 31 y su test.

## Documentación

Ninguna: la wiki no describe el contenido de la página de inicio, y `agents_wiki/cliente/arquitectura.md` ya dice que los estilos de cada componente van en su `.scss`.

## Dudas

Ninguna.

## Descartado

- Las alternativas de Decisiones: escribir `task.md` o preguntar por él; sustituir el subtítulo del issue 31; poner el nuevo antes del del 31; un elemento o una clase propios para el nuevo.

## Fuera de alcance

- Cualquier otro cambio de aspecto de la página de inicio o de la lista (el título sigue rojo, el subtítulo del 31 y el enlace, igual).
- El título de la pestaña del navegador (`<title>` de `index.html`).
- Actualizar los casos de `inicio.spec.ts` que caen: los tests los escribe Creando tests o Depurando, no una tarea.
- El servidor.
