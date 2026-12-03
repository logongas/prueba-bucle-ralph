---
type: plan
title: Tareas del título rojo de la página de inicio
description: Un paso para poner en la página de inicio del cliente Angular el título «Aplicación educativa de lista de tareas», en rojo, antes del enlace a la lista.
---

# Tareas del título rojo de la página de inicio

Poner un título en rojo en la página principal del cliente Angular, la de inicio (`/`), encima del enlace a la lista de tareas. El servidor no cambia.

## Intención

El issue pide que la página principal tenga un título y que se vea en rojo. La página principal es la de inicio, la que se abre al entrar en la aplicación, que hasta ahora es solo un enlace (el issue 20 dejó su aspecto para otro issue: este). Lo que importa es que quien abra la aplicación vea el título en rojo y debajo el mismo enlace de siempre, que sigue llevando a la lista. Nada más de la página ni de la lista cambia.

## Contexto

- La página de inicio es el componente `Inicio`, en `cliente/src/app/shared/common/inicio/`: `inicio.ts` (con `imports: [RouterLink]` y `templateUrl`, sin estilos) e `inicio.html`, que solo tiene `<a routerLink="/tareas">Lista de tareas</a>`. La ruta `''` de `cliente/src/app/app.routes.ts` lo carga.
- Los componentes enlazan sus estilos con `styleUrl` a un `.scss` propio, como `features/tarea/paginas/tarea-listado/tarea-listado.ts` (`styleUrl: './tarea-listado.scss'`). Ver `agents_wiki/cliente/arquitectura.md`, «Nombres y selectores»: los estilos de cada componente son `.scss`.
- La lista (`/tareas`) ya tiene su propio `<h1>`; no se toca.
- **Dos tests de hoy caerán**, y es lo esperado: en `cliente/src/app/shared/common/inicio/inicio.spec.ts`, «tiene un único elemento y es un enlace `<a>`» (exige un solo elemento en la página) y «no hay más texto en la página que el del enlace» (exige que todo el texto sea «Lista de tareas»). Los dos comprobaban lo que pedía el issue 20 (el inicio era solo un enlace), y con el título dejan de valer. Ninguna tarea de este plan los cambia: los actualizará la fase Creando tests o Depurando. Los otros dos casos de `inicio.spec.ts` (texto y destino del enlace) y `cliente/src/app/app.routes.spec.ts` (solo mira los `<a>`) siguen valiendo.
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · Título rojo en la página de inicio

- En `cliente/src/app/shared/common/inicio/inicio.html`, añadir **antes** del enlace un `<h1>Aplicación educativa de lista de tareas</h1>`. El enlace se queda igual (`<a routerLink="/tareas">Lista de tareas</a>`).
- Crear `cliente/src/app/shared/common/inicio/inicio.scss` con solo `h1 { color: red; }`.
- En `cliente/src/app/shared/common/inicio/inicio.ts`, añadir `styleUrl: './inicio.scss'` al `@Component`, sin quitar `imports` ni `templateUrl`.

Tests: unitarios (en el cliente: la página de inicio tiene un `<h1>` con el texto exacto «Aplicación educativa de lista de tareas», que va antes del enlace y cuyo color calculado es rojo, `rgb(255, 0, 0)`; el enlace sigue diciendo «Lista de tareas» y apuntando a `/tareas`; no hay más elementos que el título y el enlace).

## Decisiones

### El título es un `<h1>` en `Inicio`, antes del enlace, rojo con `color: red` en su `inicio.scss`

**Contexto:** el issue pide un título en rojo en la página principal y no dice qué página es, qué elemento, dónde ni qué rojo. Lo resolvió `do-factory-decidir` (modo diseño), salvo el texto, que decidió la persona (D-01 de `dudas.md`).

**Decisión:**
- La página principal es `Inicio` (ruta `/`): es la que se abre al entrar.
- El título es un `<h1>`, el primer elemento de la página, antes del enlace.
- El texto es «Aplicación educativa de lista de tareas» (D-01, respuesta de la persona).
- El rojo es `color: red` en un `inicio.scss` propio del componente, enlazado con `styleUrl`, como hacen los demás componentes. Al ser un estilo del componente, solo afecta al `<h1>` del inicio, no al de la lista.

**Alternativas descartadas:**
- Poner el título en la lista (`/tareas`): no es la página principal y ya tiene su `<h1>`.
- Un rojo en hexadecimal o el token `--mat-sys-error` de Material: el issue dice «rojo» sin más, y `--mat-sys-error` es el color de los errores, que significa otra cosa y puede cambiar con el tema.
- Estilo en línea (`style="color: red"`) en el HTML: no es como se ponen los estilos en el cliente.
- Una regla en `src/styles.scss` o en `src/styles/`: pondría rojos todos los `<h1>`, también el de la lista.
- «Inicio» o «Lista de tareas» como texto: eran las opciones de D-01; la persona eligió otro texto.

**Consecuencias:** los dos tests de `inicio.spec.ts` que exigían que el inicio fuese solo un enlace caen hasta que se actualicen (ver Contexto). Si otro issue da al inicio un estilo de la aplicación, este rojo vive en `inicio.scss` y se cambia ahí.

## Documentación

Ninguna: la wiki no describe el contenido de la página de inicio, y `agents_wiki/cliente/arquitectura.md` ya dice que los estilos de cada componente van en su `.scss`.

## Dudas

Ninguna (D-01 está resuelta en `dudas.md`).

## Descartado

- Las alternativas de Decisiones: el título en la lista, otro rojo, el estilo en línea o global, y los textos «Inicio» y «Lista de tareas».

## Fuera de alcance

- Cualquier otro cambio de aspecto de la página de inicio o de la lista.
- El título de la pestaña del navegador (`<title>` de `index.html`).
- Actualizar los tests de `inicio.spec.ts` que caen: los tests los escribe Creando tests o Depurando, no una tarea.
- El servidor.
