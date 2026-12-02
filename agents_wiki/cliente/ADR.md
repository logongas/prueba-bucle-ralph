---
type: decision
description: "Decisiones del cliente Angular: la versión de Angular y Material, el tema precompilado de Material, la fuente de los iconos, la estructura de carpetas y los nombres de las páginas de clase, y el inicio en shared/common/"
tags: []
---

# Decisiones del cliente

Cada decisión se explica con su **Contexto**, **Decisión**, **Alternativas descartadas** y **Consecuencias**. Si una decisión cambia, se reescribe aquí; este documento no es un histórico.

## ADR-01 · El cliente está en Angular 21, para usar Angular Material 21

**Contexto:** los diálogos del cliente se copian tal cual de la página de clase de diálogos, y sus plantillas usan `matIconButton` y `matButton="filled"`, que solo existen desde Angular Material 20. En Material 19, `MatIconButton` solo tiene el selector `button[mat-icon-button]` y `MatButton` no acepta `matButton`: las plantillas compilan, pero los botones quedan sin directiva y sin estilo. El cliente estaba en Angular 19.

**Decisión:** el cliente está en Angular 21 (`cliente/package.json`), subido con `ng update` un salto cada vez (19 → 20 → 21), aplicando solo las migraciones obligatorias. Angular Material y CDK van en la misma versión mayor y menor que `@angular/core`, instalados con `npm install` y no con `ng add` (que añadiría Roboto, `mat-typography` y un tema propio, y cambiaría cómo se ve la aplicación). Se mantienen los builders de `@angular-devkit/build-angular` (también el de Karma) y la detección de cambios con zone.js (`provideZoneChangeDetection` en `cliente/src/app/app.config.ts`).

**Alternativas descartadas:**

- Angular 20: cumple, pero su soporte LTS ya ha acabado.
- Angular 22: pide Node ≥22.22.3, y el sandbox de la fábrica tiene Node 22.22.1.
- Quedarse en Angular 19 con Material 19 y adaptar las plantillas (`mat-icon-button`, `mat-flat-button`): obliga a cambiar el código que se copia de las páginas de clase.
- Las migraciones opcionales de `ng update` (zoneless, el builder `@angular/build`, Vitest en vez de Karma): no hacen falta para los diálogos y cambian cómo se compila y se prueba.

**Consecuencias:**

- El cliente usa TypeScript 5.9 y necesita Node `^20.19`, `^22.12` o `>=24` (ver [Desarrollo](/comun/desarrollo.md)).
- El código de las páginas de clase escritas para Material 20 o posterior funciona sin adaptarlo.
- Las órdenes de compilar, probar y arrancar el cliente no cambian.

## ADR-02 · El tema de Material es el precompilado `azure-blue.css`, puesto en `angular.json`

**Contexto:** Angular Material necesita sus variables `--mat-sys-*` para que sus componentes (el diálogo) tengan fondo, color y tipografía. El sistema de diseño de clase, que traerá su propia parte de Material y sus tokens `--mlt-sys-*`, todavía no está en el cliente.

**Decisión:** `@angular/material/prebuilt-themes/azure-blue.css` va el primero en el array `styles` de `cliente/angular.json`, en `build` y en `test`, seguido de `src/styles.scss`. `src/styles.scss` solo hace `@use` del SASS global, que está en `src/styles/` (por ahora, `s02_vendor/material/_dialog.scss`).

**Alternativas descartadas:**

- `@include mat.theme((color: mat.$azure-palette, typography: Roboto, density: 0))` en `styles.scss`: obliga a elegir ya paleta, tipografía y densidad, que son decisiones del sistema de diseño.
- Mantener `styles.css` y poner `_dialog.scss` directamente en `angular.json`: la página de clase de estructura de carpetas dice que el SASS global se referencia desde `styles.scss`.

**Consecuencias:**

- No cambia nada visible: `azure-blue.css` es una sola regla `html{…}` que solo declara variables.
- Cuando llegue el sistema de diseño, su tema sustituye esta entrada de `angular.json`.
- Hasta entonces, las variables `--mlt-sys-*` que usa `_dialog.scss` no tienen valor y Material usa las suyas (`--mat-sys-*`).

## ADR-03 · La fuente de los iconos de Material se carga de Google Fonts, en `index.html`

**Contexto:** `MatIcon` pinta los iconos (la × de los diálogos, `<mat-icon>close</mat-icon>`) con la fuente de la clase `material-icons`. Sin ella se ve la palabra «close».

**Decisión:** un `<link href="https://fonts.googleapis.com/icon?family=Material+Icons" rel="stylesheet">` en el `<head>` de `cliente/src/index.html`, justo después del `<link rel="icon" …>`, como hace `ng add @angular/material`.

**Alternativas descartadas:**

- El paquete npm `material-icons` importado desde los estilos: añade una dependencia y copia a `dist` unos 1,86 MB de fuentes (diez ficheros) para usar uno de 128 kB.
- No cargarla: los iconos se verían como texto.

**Consecuencias:**

- El build de producción descarga la hoja de `fonts.googleapis.com` para incrustarla en `index.html`, así que `npm run build` necesita red (ver [Desarrollo](/comun/desarrollo.md)). El navegador también tiene que llegar a Google Fonts; sin red, los iconos se ven como texto.
- No se usa `ng add @angular/material` (ADR-01), así que no hay Roboto ni la clase `mat-typography` en el `<body>`.

## ADR-04 · El cliente sigue la estructura de carpetas y los nombres de las páginas de clase

**Contexto:** el cliente no tenía ninguna regla de dónde va cada cosa: todos los componentes estaban sueltos en `src/app/` con el sufijo `.component`. Se pidió ordenarlo como dicen las páginas de clase de estructura de carpetas (https://logongas.es/doku.php?id=clase:daw:diw:angular-estructura-carpetas) y de diálogos (https://logongas.es/doku.php?id=clase:daw:diw:angular-dialogos).

**Decisión:**

- Carpetas: `api/` (una carpeta por controlador del servidor), `features/<funcionalidad>/paginas|dialogos|componentes` (la funcionalidad, en singular) y `shared/ui|common`. En la raíz de `src/app/` solo van el componente raíz, `app.config.ts` y `app.routes.ts`. Las carpetas vacías no se crean.
- Nombres: sin el sufijo `.component` / `Component` (`tarea-listado.ts`, `TareaListado`).
- Selectores: las páginas que crea el router y los diálogos no tienen; los componentes que lo llevan usan el prefijo `mlt-`. El raíz conserva `app-root`, que es el que usa `index.html`.
- Rutas: cada funcionalidad tiene su `paginas/<funcionalidad>.routes.ts` (`tareaRoutes`), que `app.routes.ts` incluye con `...`.
- Diálogos: cada uno es un componente de contenido dentro de `mlt-dialogo` más un servicio con `open(ConfiguracionDialogo, …)`, que es el único sitio desde el que se abre con `MatDialog`.

**Alternativas descartadas:**

- Carpetas por tipo (`components/`, `services/`): no es lo que piden las páginas de clase.

**Consecuencias:** todo componente, servicio o diálogo nuevo del cliente tiene un sitio fijo y un nombre que se deduce de las páginas de clase. Se aplica en [arquitectura.md](arquitectura.md).

## ADR-05 · La página de inicio va a `shared/common/inicio/`

**Contexto:** la página de estructura reserva `features/<funcionalidad>/` para una funcionalidad del menú, y `shared/common/<nombre>/` para una pieza propia de la aplicación que no es funcionalidad (el marco, el login). La aplicación no tiene menú, y el inicio solo es un enlace a la lista.

**Decisión:** el inicio es `shared/common/inicio/inicio.ts` (`Inicio`, sin selector), y su ruta `''` está directamente en `app.routes.ts`.

**Alternativas descartadas:**

- `features/inicio/paginas/inicio/` con `inicio.routes.ts`: el inicio no es una funcionalidad del menú, que es lo que la página pide para `features/`.

**Consecuencias:**

- `features/` solo tiene funcionalidades con su propia opción de menú.
- Si algún día el inicio pasa a ser una opción del menú, se mueve a `features/`.
- Cuando llegue el marco (`main-layout`), irá al lado, en `shared/common/`.
