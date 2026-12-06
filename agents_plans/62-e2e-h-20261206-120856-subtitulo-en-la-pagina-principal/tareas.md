---
type: plan
title: Tareas del quinto subtítulo gris de la página de inicio
description: Un paso para añadir en la página de inicio del cliente Angular, debajo del título y de los cuatro subtítulos que ya hay, el subtítulo «Prueba 20261206-120856» en gris.
---

# Tareas del quinto subtítulo gris de la página de inicio

Añadir debajo del título de la página principal del cliente Angular, la de inicio (`/`), el subtítulo «Prueba 20261206-120856» en gris, sin quitar ni mover los cuatro subtítulos que ya tiene. El servidor no cambia.

## Intención

El issue pide que, debajo del título de la página principal, se vea el subtítulo «Prueba 20261206-120856» en gris. Lo que importa es que quien abra la aplicación vea ese texto en gris bajo el título, y que todo lo que ya había (el título rojo, los subtítulos grises «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320» y «Prueba 20261206-102824» y el enlace a la lista) siga igual y en su sitio.

## Contexto

- La página principal es `Inicio` (ruta `''` de `cliente/src/app/app.routes.ts`), en `cliente/src/app/shared/common/inicio/`. Hoy:
  - `inicio.html`: `<h1>Aplicación educativa de lista de tareas</h1>`, debajo `<p>Prueba 20261206-075140</p>`, `<p>Prueba 20261206-092653</p>`, `<p>Prueba 20261206-095320</p>`, `<p>Prueba 20261206-102824</p>` y debajo `<a routerLink="/tareas">Lista de tareas</a>`.
  - `inicio.scss`: `h1 { color: red; }` y `p { color: gray; }`.
  - `inicio.ts`: `imports: [RouterLink]`, `templateUrl: './inicio.html'`, `styleUrl: './inicio.scss'`.
- El título rojo lo puso el issue 23 y los subtítulos, los issues 31, 44, 45 y 46 (`agents_plans/31-…`, `44-…`, `45-…` y `agents_plans/46-e2e-j-20261206-102824-texto-de-bienvenida/tareas.md`), que pidieron lo mismo con otro texto. Sus Decisiones siguen valiendo: el subtítulo es un `<p>`, el gris es `color: gray` en la regla `p` de `inicio.scss` y un subtítulo nuevo se añade después de los que hay, sin quitar ni mover ninguno. La regla `p` ya pone gris cualquier `<p>` del inicio, así que el nuevo no necesita CSS.
- **Nueve casos de hoy caerán**, y es lo esperado: en `cliente/src/app/shared/common/inicio/inicio.spec.ts`, los que exigen exactamente cuatro `<p>` (`parrafos.length` igual a 4) o los elementos `['H1', 'P', 'P', 'P', 'P', 'A']`: «los únicos elementos son el título, los cuatro subtítulos y el enlace», «hay exactamente cuatro `<p>`…», «el subtítulo «Prueba 20261206-092653» va justo después del «Prueba 20261206-075140»», «el color calculado del subtítulo «Prueba 20261206-092653» es gris», «el subtítulo «Prueba 20261206-095320» va justo después del «Prueba 20261206-092653»», «el color calculado del subtítulo «Prueba 20261206-095320» es gris», «el subtítulo «Prueba 20261206-102824» va justo después del «Prueba 20261206-095320»», «… va justo antes del enlace» y «el color calculado del subtítulo «Prueba 20261206-102824» es gris». Ninguna tarea los cambia: los actualizará la fase Creando tests o Depurando. Los demás casos siguen valiendo.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · Quinto subtítulo gris en la página de inicio

- En `cliente/src/app/shared/common/inicio/inicio.html`, añadir `<p>Prueba 20261206-120856</p>` después del `<p>Prueba 20261206-102824</p>` y antes del enlace. El `<h1>`, los cuatro `<p>` que ya hay y el enlace se quedan igual.
- `inicio.scss` e `inicio.ts` no cambian: la regla `p { color: gray; }` ya lo pone gris.

Tests: unitarios (en el cliente: la página de inicio tiene un `<p>` con el texto exacto «Prueba 20261206-120856», que va justo después del `<p>` «Prueba 20261206-102824» y justo antes del enlace, y cuyo color calculado es gris, `rgb(128, 128, 128)`; los `<p>` «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320» y «Prueba 20261206-102824» siguen seguidos justo después del `<h1>`, en ese orden y en gris; el `<h1>` sigue con su texto y en rojo, y el enlace sigue diciendo «Lista de tareas» y apuntando a `/tareas`; los únicos elementos son `H1`, `P`, `P`, `P`, `P`, `P` y `A`, en ese orden, y hay exactamente cinco `<p>`).

## Decisiones

### El nuevo subtítulo se añade después de los de los issues 31, 44, 45 y 46, sin quitar ni mover los que hay

**Contexto:** el issue pide «añade debajo del título … el subtítulo «Prueba 20261206-120856»», pero la página ya tiene debajo del título los subtítulos de los issues 31, 44, 45 y 46, y el issue no dice qué pasa con ellos. Lo resolvió `do-factory-decidir` (modo diseño, clasificador: clara), siguiendo la misma decisión de los issues 44, 45 y 46.

**Decisión:** se añade un `<p>Prueba 20261206-120856</p>` entre el `<p>` del issue 46 y el enlace. Orden final: título, «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320», «Prueba 20261206-102824», «Prueba 20261206-120856», enlace. Gris con la regla `p` que ya hay.

**Alternativas descartadas:**
- Sustituir los subtítulos que hay por el nuevo: el issue dice «añade», no «cambia», y quitaría textos que nadie ha pedido quitar.
- Poner el nuevo justo debajo del título, antes de los que hay: baja de sitio los otros cuatro, un cambio visible que el issue no pide, y contradice la decisión de los issues 44, 45 y 46.
- Darle al nuevo un elemento o una clase propios: la regla `p` ya da el gris y el issue 31 decidió que el subtítulo es un `<p>`.

**Consecuencias:** se ven cinco subtítulos grises seguidos. Los casos de `inicio.spec.ts` que exigen exactamente cuatro `<p>` o los elementos `H1`, `P`, `P`, `P`, `P`, `A` caen hasta que se actualicen (ver Contexto).

## Documentación

Ninguna: la wiki no describe el contenido de la página de inicio, y `agents_wiki/cliente/arquitectura.md` ya dice que los estilos de cada componente van en su `.scss`.

## Dudas

Ninguna.

## Descartado

- Las alternativas de Decisiones: sustituir los subtítulos que hay, poner el nuevo antes de ellos y un elemento o una clase propios para el nuevo.

## Fuera de alcance

- Cualquier otro cambio de aspecto de la página de inicio o de la lista (el título sigue rojo; los subtítulos de los issues 31, 44, 45 y 46 y el enlace, igual).
- El título de la pestaña del navegador (`<title>` de `index.html`).
- Actualizar los casos de `inicio.spec.ts` que caen: los tests los escribe Creando tests o Depurando, no una tarea.
- El fichero `servidor/src/main/java/E2eRoto20261206-095320.java`, que dejó la persona y no tiene que ver con este issue.
- El servidor.
