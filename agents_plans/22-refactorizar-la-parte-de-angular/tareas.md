---
type: plan
title: Tareas de la refactorización del cliente Angular
description: Siete pasos para subir el cliente a Angular 21 con Material 21, sacar las llamadas al servidor a api/, mover las páginas a la estructura de carpetas de clase y añadir mlt-dialogo y DialogoConfirmar.
sources:
  - resource: diseno.md
revisado-contra: 9e2f2de61307db191ce0ed3539edea08b9b5cbca
---

# Tareas de la refactorización del cliente Angular

Los pasos, en orden, para dejar el cliente como dice [diseno.md](diseno.md) y cumplir [spec.md](spec.md) (ESC-01 a ESC-10). Cada tarea deja el cliente compilando con `cd cliente && npm run build`.

## Intención

La de [spec.md](spec.md): reordenar el cliente en la estructura de carpetas de clase y dejar los diálogos listos, sin que quien usa la aplicación note nada. El orden de las tareas busca que cada paso se pueda comprobar solo y que, si algo se rompe, se sepa qué paso lo rompió:

1. Primero la subida de versión, sin mover nada: si la build o los tests de siempre fallan, es por la subida.
2. Después Material y los estilos, que no cambian nada visible.
3. Después `api/` y su uso desde la lista, todavía en su sitio: los tests de siempre (`app.component.spec.ts`) siguen compilando y comprueban que las peticiones no han cambiado (ESC-04).
4. Después el movimiento de ficheros, que es lo que rompe la compilación de los tests de siempre hasta que Depurando los mueva ([spec.md](spec.md), «Los tests existentes los mueve y ajusta Depurando»).
5. Al final los diálogos, que no usa nadie (ESC-09).

## Contexto

- El cliente de hoy está en [spec.md](spec.md), «Contexto», y cómo debe quedar, fichero a fichero, en [diseno.md](diseno.md).
- Las órdenes de instalar, compilar, probar y arrancar el cliente están en `agents_wiki/comun/desarrollo.md`.
- `tsconfig.app.json` solo compila `src/main.ts` y lo que importa. Lo que no importa nadie (los servicios de `api/` en TAREA-03, los diálogos en TAREA-06 y TAREA-07) no lo comprueba `npm run build`: lo compilan sus tests de Karma.
- Los diálogos se copian de la página de clase https://logongas.es/doku.php?id=clase:daw:diw:angular-dialogos (con `&do=export_raw` se descarga el texto). Qué sección da cada fichero está en [diseno.md](diseno.md), «Diálogos».

## Tareas

### TAREA-01 · Subir el cliente a Angular 21

En `cliente/`, como dice [diseno.md](diseno.md), «Subida de versión», pasos 1 y 2:

- `npx ng update @angular/core@20 @angular/cli@20`, y después `npx ng update @angular/core@21 @angular/cli@21`.
- Solo las migraciones obligatorias. `app.config.ts` conserva `provideZoneChangeDetection({ eventCoalescing: true })` y `angular.json` sigue con los builders de `@angular-devkit/build-angular` (también el de Karma).
- `package.json` y `package-lock.json` regenerados, en el commit.
- No se mueve ni se renombra ningún fichero de `src/app/`.

Al acabar, además de `npm run build`, los tests de siempre (`npx ng test --no-watch --browsers=ChromeHeadless`) tienen que seguir pasando: no se ha tocado el código, así que si fallan es por la subida.

Tests: no

### TAREA-02 · Angular Material, estilos globales y fuente del icono

- `npm install @angular/material@21 @angular/cdk@21`, con la misma versión menor que `@angular/core` ([diseno.md](diseno.md), «Subida de versión», paso 3). Sin `ng add`.
- `src/styles.css` pasa a `src/styles.scss`, con solo el `@use` de `_dialog.scss` ([diseno.md](diseno.md), «Estilos globales»).
- `src/styles/s02_vendor/material/_dialog.scss`, copiado tal cual de la página de diálogos, sección «Personalizar el contenedor de Material».
- En `angular.json`, el array `styles` de `build` y de `test` con `@angular/material/prebuilt-themes/azure-blue.css` y `src/styles.scss`, en ese orden.
- En `src/index.html`, el `<link>` a Material Icons después del `<link rel="icon" …>` ([diseno.md](diseno.md), «El icono ×»). Nada más de `index.html` cambia.

La aplicación se ve igual que antes (ESC-09).

Tests: no

### TAREA-03 · Los servicios de `api/`

Crear, como dice [diseno.md](diseno.md), «`api/`»:

- `src/app/api/api.ts`, con `API_BASE_URL`, `apiUrl()` y `mensajesError()`.
- `src/app/api/tareas/tarea.model.ts`, con la interfaz `Tarea`.
- `src/app/api/tareas/tareas-api.ts`, con `TareasApi` y sus métodos `listar()`, `crear()`, `cambiarCompletada()` y `borrar()`.
- `src/app/api/health/health-api.ts`, con `HealthApi` y su método `estado()`.

Todavía no los usa nadie: `app.component.ts` no se toca (lo cambia TAREA-04).

Tests: unitarios (`api/tareas/tareas-api.spec.ts` y `api/health/health-api.spec.ts`, de [diseno.md](diseno.md), «Tests»: método, URL y cuerpo de cada petición, ESC-04)

### TAREA-04 · La lista hace sus llamadas con `api/`

En `src/app/app.component.ts`, sin moverlo ni renombrarlo todavía, lo que dice [diseno.md](diseno.md), «`TareaListado` (antes `AppComponent`)», salvo el nombre, la carpeta y el selector, que cambian en TAREA-05:

- Inyecta `TareasApi` y `HealthApi` en vez de `HttpClient`, y cada `this.http.…` pasa a la llamada equivalente del servicio, con los mismos `subscribe` y la misma lógica.
- El error al añadir sale de `mensajesError(err)[0] ?? ''`.
- `Tarea` se importa de `api/tareas/tarea.model`. `app.component.ts` la sigue exportando (`export type { Tarea } from …` o equivalente), porque `app.component.spec.ts` la importa de `./app.component` hasta que Depurando lo mueva.
- Lo público del componente, la plantilla y el CSS no cambian.

Al acabar, `app.component.spec.ts` tiene que seguir pasando sin tocarlo: comprueba con `HttpTestingController` que las peticiones son las mismas (ESC-03 y ESC-04).

Tests: no (lo comprueban los tests de siempre de la lista)

### TAREA-05 · Páginas, raíz y rutas en la estructura de carpetas de clase

Mover y renombrar como dicen [diseno.md](diseno.md), «Árbol de `src/app/`» y «Páginas y rutas»:

- `app.component.{ts,html,css}` → `features/tarea/paginas/tarea-listado/tarea-listado.{ts,html,scss}`, clase `TareaListado`, sin selector. Ya no reexporta `Tarea`.
- `inicio.component.{ts,html}` → `shared/common/inicio/inicio.{ts,html}`, clase `Inicio`, sin selector.
- `raiz.component.{ts,html}` → `raiz.{ts,html}`, clase `Raiz`, con selector `app-root`. `main.ts` arranca `Raiz`.
- `features/tarea/paginas/tarea.routes.ts` con `tareaRoutes`, y `app.routes.ts` con `''` → `Inicio`, `...tareaRoutes` y `'**'` → `''`.
- Se mueven con `git mv`, para que git siga su historia.
- Los `.spec.ts` no se tocan: dejan de compilar y los mueve Depurando adonde dice el árbol de [diseno.md](diseno.md) ([spec.md](spec.md), «Los tests existentes los mueve y ajusta Depurando»). El informe lo dice, para que la vuelta siguiente lo sepa.

Al acabar, en `src/app/` solo quedan sueltos `raiz.*`, `app.config.ts`, `app.routes.ts` y los `.spec.ts` viejos (ESC-05). La aplicación se ve y funciona igual (ESC-01 a ESC-03).

Tests: no (los cubren los tests de siempre, que mueve Depurando)

### TAREA-06 · El marco de los diálogos: `mlt-dialogo`

Crear `shared/ui/componentes/dialogo/dialogo.ts`, `dialogo.html` y `dialogo.scss`, copiados tal cual de la página de diálogos, sección «El marco: mlt-dialogo» ([diseno.md](diseno.md), «Diálogos»). Ofrece `Dialogo` (selector `mlt-dialogo`) y `ConfiguracionDialogo` (ESC-07). No lo usa ninguna página (ESC-09).

Tests: unitarios (`shared/ui/componentes/dialogo/dialogo.spec.ts`, de [diseno.md](diseno.md), «Tests»: el título, el botón × con `aria-label="Cerrar"` y el contenido proyectado, ESC-07)

### TAREA-07 · El diálogo de confirmación: `DialogoConfirmar` y su servicio

Crear `shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.ts`, `dialogo-confirmar.html` y `dialogo-confirmar-service.ts`, copiados tal cual de la página de diálogos, sección «Ejemplo: Confirmar» ([diseno.md](diseno.md), «Diálogos» y «Flujo de `DialogoConfirmarService.open()`»). No lo usa ninguna página: ninguna inyecta `DialogoConfirmarService` (ESC-09).

Tests: unitarios (`shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.spec.ts`, de [diseno.md](diseno.md), «Tests»: `open()` da `true` con «Aceptar» y `false` con «Cancelar», la × o Escape, y abre con `role` `alertdialog`, el `aria-label` del título y los anchos 480px y 90vw por defecto, ESC-08)

## Decisiones

### La lista pasa a `api/` antes de moverse

**Contexto:** [diseno.md](diseno.md) dice cómo queda `TareaListado`, pero no si sacar las llamadas a `api/` y mover el componente se hace a la vez. `app.component.spec.ts` comprueba con `HttpTestingController` todas las peticiones de la lista, y deja de compilar en cuanto el componente se mueve.

**Decisión:** dos tareas. TAREA-04 cambia las llamadas con el componente en su sitio (y `Tarea` reexportada), y TAREA-05 lo mueve.

**Alternativas descartadas:**

- Una sola tarea que haga las dos cosas: si cambiara alguna petición, no habría ningún test que lo viera hasta que Depurando moviera `app.component.spec.ts`, y no se sabría si el fallo es de la refactorización de las llamadas o del movimiento.

**Consecuencias:** entre TAREA-04 y TAREA-05, `app.component.ts` reexporta `Tarea`; la reexportación desaparece al moverlo.

## Documentación

Lo de [spec.md](spec.md) y [diseno.md](diseno.md), «Documentación». Qué tarea la escribe:

- **TAREA-01**: `agents_wiki/cliente/ADR.md` (nuevo), con la decisión de Angular 21 y Material 21 de [diseno.md](diseno.md). `agents_wiki/comun/desarrollo.md` solo si la subida cambia alguna orden (no debería).
- **TAREA-02**: `agents_wiki/cliente/ADR.md`, el tema `azure-blue.css` y la fuente del icono.
- **TAREA-05**: `agents_wiki/cliente/arquitectura.md` (nueva), con el árbol, los nombres, los selectores, `api/` y los estilos globales; `agents_wiki/cliente/ADR.md`, la estructura de carpetas de [spec.md](spec.md) y el inicio en `shared/common/`; y la sección «Cliente» de `agents_wiki/index.md`.
- **TAREA-07**: `agents_wiki/cliente/arquitectura.md`, cómo se crea y se abre un diálogo.

## Dudas

Ninguna.

## Descartado

- Una tarea para mover los tests de siempre: lo hace Depurando ([spec.md](spec.md), «Los tests existentes los mueve y ajusta Depurando»).
- Juntar TAREA-04 y TAREA-05 (ver Decisiones).
- Lo descartado en [spec.md](spec.md) y [diseno.md](diseno.md).

## Fuera de alcance

Lo de [spec.md](spec.md) y [diseno.md](diseno.md).
