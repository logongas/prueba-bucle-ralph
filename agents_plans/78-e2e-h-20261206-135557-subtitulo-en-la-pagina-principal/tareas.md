---
type: plan
title: Tareas del subtítulo gris «Prueba 20261206-135557» de la página de inicio
description: Un paso para añadir en la página de inicio del cliente Angular, debajo del título y de los siete subtítulos que ya hay, el subtítulo «Prueba 20261206-135557» en gris.
---

# Tareas del subtítulo gris «Prueba 20261206-135557» de la página de inicio

Añadir el subtítulo «Prueba 20261206-135557» en gris debajo del título de la página principal del cliente Angular, la de inicio (`/`), sin quitar ni mover los siete subtítulos que ya tiene. El servidor no cambia.

## Intención

El issue pide que, debajo del título de la página principal, se vea el subtítulo «Prueba 20261206-135557» en gris. Lo que importa es que quien abra la aplicación vea ese texto en gris bajo el título. Todo lo que ya había tiene que seguir igual y en su sitio: el título rojo, los subtítulos grises «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320», «Prueba 20261206-102824», «Prueba 20261206-120856», «Red 20261206-122813» y «Conflicto 20261206-124936», y el enlace a la lista.

## Contexto

- La página principal es `Inicio` (ruta `''` de `cliente/src/app/app.routes.ts`), en `cliente/src/app/shared/common/inicio/`. Hoy:
  - `inicio.html`: `<h1>Aplicación educativa de lista de tareas</h1>`; debajo, los `<p>` «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320», «Prueba 20261206-102824», «Prueba 20261206-120856», «Red 20261206-122813» y «Conflicto 20261206-124936»; debajo, `<a routerLink="/tareas">Lista de tareas</a>`.
  - `inicio.scss`: `h1 { color: red; }` y `p { color: gray; }`.
  - `inicio.ts`: `imports: [RouterLink]`, `templateUrl: './inicio.html'`, `styleUrl: './inicio.scss'`.
- El título rojo lo puso el issue 23 y los subtítulos, los issues 31, 44, 45, 46, 62, 63 y 64, que pidieron lo mismo con otro texto (`agents_plans/64-e2e-j-20261206-124936-subtitulo-del-conflicto/tareas.md` y los anteriores). Sus Decisiones siguen valiendo:
  - el subtítulo es un `<p>`;
  - el gris es `color: gray` en la regla `p` de `inicio.scss`;
  - un subtítulo nuevo se añade después de los que hay, sin quitar ni mover ninguno.

  La regla `p` ya pone gris cualquier `<p>` del inicio, así que el nuevo no necesita CSS.
- **Quince casos de hoy caerán, y es lo esperado.** Están en `cliente/src/app/shared/common/inicio/inicio.spec.ts` y exigen exactamente siete `<p>` (`parrafos.length` igual a 7), los elementos `['H1', 'P', 'P', 'P', 'P', 'P', 'P', 'P', 'A']` o que el `<p>` «Conflicto 20261206-124936» vaya justo antes del enlace:
  - «los únicos elementos son el título, los siete subtítulos y el enlace»;
  - «hay exactamente siete `<p>`…»;
  - los de «va justo después» y «el color calculado … es gris» de los subtítulos «Prueba 20261206-092653», «Prueba 20261206-095320», «Prueba 20261206-102824», «Prueba 20261206-120856», «Red 20261206-122813» y «Conflicto 20261206-124936»;
  - «el subtítulo «Conflicto 20261206-124936» va justo antes del enlace».

  Ninguna tarea los cambia: los actualizará la fase Creando tests o Depurando. Los demás casos siguen valiendo.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · Octavo subtítulo gris en la página de inicio

- En `cliente/src/app/shared/common/inicio/inicio.html`, añadir `<p>Prueba 20261206-135557</p>` después del `<p>Conflicto 20261206-124936</p>` y antes del enlace. El `<h1>`, los siete `<p>` que ya hay y el enlace se quedan igual.
- `inicio.scss` e `inicio.ts` no cambian: la regla `p { color: gray; }` ya lo pone gris.

Tests: unitarios (en el cliente). Tienen que comprobar:
- la página de inicio tiene un `<p>` con el texto exacto «Prueba 20261206-135557», que va justo después del `<p>` «Conflicto 20261206-124936» y justo antes del enlace, y cuyo color calculado es gris, `rgb(128, 128, 128)`;
- los `<p>` «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320», «Prueba 20261206-102824», «Prueba 20261206-120856», «Red 20261206-122813» y «Conflicto 20261206-124936» siguen seguidos justo después del `<h1>`, en ese orden y en gris;
- el `<h1>` sigue con su texto y en rojo, y el enlace sigue diciendo «Lista de tareas» y apuntando a `/tareas`;
- los únicos elementos son `H1`, ocho `P` y `A`, en ese orden, y hay exactamente ocho `<p>`.

## Decisiones

### El nuevo subtítulo se añade después de los de los issues 31, 44, 45, 46, 62, 63 y 64, sin quitar ni mover los que hay

**Contexto:** el issue pide «añade debajo del título … el subtítulo «Prueba 20261206-135557»». Pero debajo del título ya están los subtítulos de los issues 31, 44, 45, 46, 62, 63 y 64, y el issue no dice qué pasa con ellos. Lo resolvió `do-factory-decidir` (modo diseño, clasificador: clara), igual que en los issues anteriores.

**Decisión:** se añade un `<p>Prueba 20261206-135557</p>` entre el `<p>` del issue 64 y el enlace. El orden final es:
1. el título;
2. «Prueba 20261206-075140»;
3. «Prueba 20261206-092653»;
4. «Prueba 20261206-095320»;
5. «Prueba 20261206-102824»;
6. «Prueba 20261206-120856»;
7. «Red 20261206-122813»;
8. «Conflicto 20261206-124936»;
9. «Prueba 20261206-135557»;
10. el enlace.

El gris lo da la regla `p` que ya hay.

**Alternativas descartadas:**
- Sustituir los subtítulos que hay por el nuevo: el issue dice «añade», no «cambia», y quitaría textos que nadie ha pedido quitar.
- Poner el nuevo justo debajo del título, antes de los que hay: bajaría de sitio los otros siete, un cambio visible que el issue no pide, y contradice la decisión de los issues anteriores.
- Darle al nuevo un elemento o una clase propios: la regla `p` ya da el gris, y el issue 31 decidió que el subtítulo es un `<p>`.

**Consecuencias:** se ven ocho subtítulos grises seguidos. Los casos de `inicio.spec.ts` que exigen exactamente siete `<p>`, los elementos `H1`, siete `P` y `A`, o que «Conflicto 20261206-124936» vaya justo antes del enlace caen hasta que se actualicen (ver Contexto).

## Documentación

Ninguna: la wiki no describe el contenido de la página de inicio, y `agents_wiki/cliente/arquitectura.md` ya dice que los estilos de cada componente van en su `.scss`.

## Dudas

Ninguna.

## Descartado

- Las alternativas de Decisiones: sustituir los subtítulos que hay, poner el nuevo antes de ellos y darle un elemento o una clase propios.

## Fuera de alcance

- Cualquier otro cambio de aspecto de la página de inicio o de la lista: el título sigue rojo, y los subtítulos de los issues 31, 44, 45, 46, 62, 63 y 64 y el enlace, igual.
- El título de la pestaña del navegador (`<title>` de `index.html`).
- Actualizar los casos de `inicio.spec.ts` que caen: los tests los escribe Creando tests o Depurando, no una tarea.
- Los ficheros `servidor/src/main/java/E2eRoto*.java` y `e2e/*.txt`, que dejó la persona y no tienen que ver con este issue.
- El servidor.
