---
type: plan
title: Tareas de la página de inicio
description: Dos pasos para añadir al cliente Angular una página de inicio en «/» con solo un enlace a la lista de tareas, que pasa a «/tareas».
---

# Tareas de la página de inicio

Añadir al cliente Angular una página de inicio, la que se ve al abrir la aplicación, que solo tiene un enlace a la página de la lista de tareas. El servidor no cambia.

## Intención

El issue pide una página de inicio que lleve a la lista de tareas y que, por ahora, sea **solo** un enlace: cómo se ve lo decidirá otro issue. Lo que importa es que se entre por el inicio y desde ahí se llegue a la lista, sin cambiar nada de lo que la lista ya hace (añadir, ver, completar y borrar, ver `agents_wiki/comun/producto.md`). Por eso la lista no se toca: solo cambia la URL desde la que se llega a ella.

## Contexto

- El cliente no tiene router. `cliente/src/main.ts` arranca `AppComponent` (`cliente/src/app/app.component.ts`, selector `app-root`), que muestra en una sola plantilla el título, el estado del servidor y toda la lista. `cliente/src/index.html` tiene `<app-root></app-root>`.
- `cliente/src/app/app.config.ts` solo tiene `provideZoneChangeDetection` y `provideHttpClient`. `@angular/router` ya está en `cliente/package.json`: no hay que instalar nada.
- `cliente/src/app/app.component.spec.ts` crea `AppComponent` directamente e importa `Tarea` de `./app.component`. Con este plan sigue valiendo sin cambios, porque `AppComponent` no se toca.
- Los componentes del cliente están sueltos en `cliente/src/app/`, con su plantilla en un `.html` aparte (`templateUrl`).
- Cómo se compila y se prueba el cliente: `agents_wiki/comun/desarrollo.md`.

## Tareas

### TAREA-01 · Componente de la página de inicio

Crear el componente standalone `InicioComponent` en `cliente/src/app/inicio.component.ts`, con su plantilla `cliente/src/app/inicio.component.html` e importando `RouterLink`. La plantilla tiene **solo** un enlace: `<a routerLink="/tareas">Lista de tareas</a>`. Sin título, sin otros elementos y sin estilos (ni `.css` ni `styleUrl`). Todavía no se usa en ninguna ruta: eso es la TAREA-02.

Tests: unitarios (en el cliente: la página tiene un único elemento, un enlace con el texto exacto «Lista de tareas» que apunta a `/tareas`).

### TAREA-02 · Router: el inicio en «/» y la lista en «/tareas»

- Crear `cliente/src/app/app.routes.ts` con las rutas, en este orden:
  - `''` → `InicioComponent`.
  - `'tareas'` → `AppComponent` (la lista de hoy, sin cambiarla).
  - `'**'` → `redirectTo: ''` (cualquier URL que no existe lleva al inicio).
- En `cliente/src/app/app.config.ts`, añadir `provideRouter(routes)` a los `providers`, sin quitar los que hay.
- Crear el componente raíz `RaizComponent` en `cliente/src/app/raiz.component.ts`, con plantilla `cliente/src/app/raiz.component.html` que solo tiene `<router-outlet />`, importando `RouterOutlet`, con selector `app-root` (el de `index.html`).
- En `cliente/src/main.ts`, arrancar `RaizComponent` en vez de `AppComponent`.
- `AppComponent` (su `.ts`, `.html` y `.css`) e `index.html` no se tocan.

Tests: unitarios (en el cliente: con las rutas de la aplicación, `/` muestra el enlace del inicio; `/tareas` muestra la lista; pulsar el enlace del inicio lleva a `/tareas`; una URL que no existe, como `/no-existe`, acaba en `/` con el inicio).

## Decisiones

### La página de inicio va en «/», la lista en «/tareas» y AppComponent sigue siendo la lista bajo una raíz nueva

**Contexto:** el issue pide una página de inicio con solo un enlace a la lista, y no dice ni las URLs, ni el texto del enlace, ni qué pasa con una URL que no existe, ni cómo repartir el código. Hoy `AppComponent` es la lista entera y tiene 751 líneas de tests en `cliente/src/app/app.component.spec.ts` que lo crean directamente. Lo resolvió `do-factory-decidir` (modo diseño, con juez).

**Decisión:**
- El inicio está en `/`, que es lo que se abre al arrancar (`http://localhost:4200/`): es por donde se entra. La lista está en `/tareas`.
- El enlace dice «Lista de tareas», el mismo nombre que el título de la lista.
- Una URL que no existe redirige a `/`.
- `AppComponent` sigue siendo la página de la lista, sin cambios; la carga la ruta `/tareas`. Un componente raíz nuevo, `RaizComponent`, solo con `<router-outlet />`, es el que arranca `main.ts`.

**Alternativas descartadas:**
- Lista en `/` e inicio en `/inicio`: al abrir la aplicación se vería la lista y al inicio solo se llegaría escribiendo su URL, así que no «lleva» a la lista.
- Lista en `/lista` y una página «Página no encontrada» para las URL que no existen: es un componente más que el issue no pide («Solo es eso»); la redirección es una línea.
- Mover la lista a un `TareasComponent` nuevo y dejar `AppComponent` solo con el `<router-outlet />`: `app.component.spec.ts` deja de compilar y toda la suite de Karma cae hasta que Depurando la reescriba, para llegar a lo mismo que ve quien usa la aplicación.
- Mostrar el inicio con un `@if` dentro de `AppComponent`, sin router: no hay dos páginas con su URL.

**Consecuencias:** el nombre `AppComponent` no dice que es la página de la lista, y hay dos componentes con selector `app-root` (la raíz, en `index.html`, y la lista, que pinta el router dentro de ella); funciona, pero renombrarlo sería cosa de otro issue. Al recargar en `/tareas` con `npm start` funciona, porque el servidor de desarrollo de Angular devuelve `index.html` en cualquier ruta; si algún día se sirve el build desde otro servidor, tendrá que hacer lo mismo.

## Documentación

Ninguna: la wiki no documenta el cliente.

## Dudas

Ninguna.

## Descartado

- La URL de la lista en `/` y del inicio en `/inicio`, un componente «Página no encontrada» y mover la lista a otro componente (ver Decisiones).
- Un título en la página de inicio o un enlace de vuelta desde la lista al inicio: el issue dice que el inicio es «simplemente» un enlace y que «Solo es eso».

## Fuera de alcance

- El aspecto visual de la página de inicio (estilos, títulos, textos de presentación): lo tratará otro issue, como dice el issue.
- Renombrar `AppComponent` o cambiar nada de la lista de tareas.
- Cómo se sirve el build del cliente fuera del servidor de desarrollo.
- El servidor.
