---
type: tecnico
description: "Cómo está hecho el cliente Angular: Angular 21 con Material 21, la estructura de carpetas (features/, shared/, api/), los nombres, los selectores y las rutas, el marco de los diálogos (mlt-dialogo) y cómo se crea y se abre un diálogo (DialogoConfirmar), los servicios de api/ que hacen las peticiones al servidor, los estilos globales (tema precompilado de Material y styles.scss con el SASS de src/styles/) y la fuente de los iconos"
tags: []
---

# Arquitectura del cliente

El cliente está en Angular 21 y usa Angular Material 21 (ADR-01 de [ADR.md](ADR.md)), instalado sin `ng add`: no hay Roboto ni la clase `mat-typography` en el `<body>`.

## Dónde va cada cosa

`cliente/src/app/` sigue la estructura de carpetas de la página de clase (ADR-04 de [ADR.md](ADR.md)):

```
cliente/src/
├─ main.ts                       arranca Raiz (bootstrapApplication(Raiz, appConfig))
└─ app/
   ├─ raiz.ts, raiz.html         Raiz, selector app-root, solo <router-outlet />
   ├─ app.config.ts              providers de la aplicación
   ├─ app.routes.ts              rutas de la aplicación
   ├─ api/                       un servicio por controlador del servidor (ver abajo)
   ├─ shared/
   │  ├─ common/
   │  │  └─ inicio/              Inicio, la página de inicio
   │  └─ ui/
   │     ├─ componentes/
   │     │  └─ dialogo/          Dialogo (mlt-dialogo), el marco de los diálogos
   │     └─ dialogos/
   │        └─ dialogo-confirmar/  DialogoConfirmar y DialogoConfirmarService
   └─ features/
      └─ tarea/
         └─ paginas/
            ├─ tarea.routes.ts   tareaRoutes
            └─ tarea-listado/    TareaListado, la lista de tareas
```

- **`features/<funcionalidad>/`**: una carpeta por funcionalidad del menú, en singular, con `paginas/`, `dialogos/` y `componentes/` según lo que tenga. Cada página va en su carpeta dentro de `paginas/`.
- **`shared/ui/`**: piezas de interfaz que no son de ninguna funcionalidad; **`shared/common/`**: piezas propias de esta aplicación que no son funcionalidad. El inicio está en `shared/common/inicio/` porque la aplicación no tiene menú (ADR-05 de [ADR.md](ADR.md)).
- **En la raíz de `src/app/`** solo van `raiz.*`, `app.config.ts` y `app.routes.ts`.
- **Las carpetas vacías no se crean**: si no hay nada que poner en `core/`, `dialogos/`… no existen.

### Nombres y selectores

- Ficheros y clases sin el sufijo `.component` / `Component`: `tarea-listado.ts` con `TareaListado`, `inicio.ts` con `Inicio`. Los estilos de cada componente son `.scss`.
- Las páginas que crea el router (`Inicio`, `TareaListado`) no tienen selector. Los componentes con selector usan el prefijo `mlt-`. `Raiz` conserva `app-root`, que es el que usa `cliente/src/index.html`.

### Rutas

Cada funcionalidad declara sus rutas en `features/<funcionalidad>/paginas/<funcionalidad>.routes.ts` (`tareaRoutes`: `tareas` → `TareaListado`). `app.routes.ts` pone `''` → `Inicio`, incluye `...tareaRoutes` y termina con `'**'`, que redirige a `''`. Todas las páginas se cargan desde el principio, sin `loadComponent`.

## El marco de los diálogos: `mlt-dialogo`

`shared/ui/componentes/dialogo/` (`dialogo.ts`, `dialogo.html` y `dialogo.scss`) es el de la página de clase de diálogos (https://logongas.es/doku.php?id=clase:daw:diw:angular-dialogos), sección «El marco: mlt-dialogo», copiado sin cambios: no se modifica. Ofrece:

- `Dialogo`, selector `mlt-dialogo`, con el input obligatorio `titulo`: la cabecera con el título y el botón × (`mat-dialog-close`, `aria-label="Cerrar"`) y, debajo, el contenido que se le proyecta.
- `ConfiguracionDialogo` (`titulo`, y opcionales `width` y `maxWidth`), el primer argumento del `open()` de los servicios de diálogo.

Usa `ViewEncapsulation.None` y la clase BEM `c-dialogo` en el host; sus estilos usan los tokens `--mlt-sys-*`, que todavía no tienen valor (ver [Estilos globales](#estilos-globales)).

## Cómo se crea y se abre un diálogo

Como en la página de clase de diálogos, un diálogo son dos piezas en la misma carpeta: `shared/ui/dialogos/<dialogo>/` si sirve para cualquier funcionalidad, o `features/<funcionalidad>/dialogos/<dialogo>/` si es de una sola (ADR-04 de [ADR.md](ADR.md)).

- **El componente de contenido** (`dialogo-x.ts` y `dialogo-x.html`, clase `DialogoX`, sin selector): su plantilla va entera dentro de `<mlt-dialogo [titulo]="data.titulo">`, y sus datos los recibe con `inject<DatosDialogoX>(MAT_DIALOG_DATA)`.
- **El servicio** (`dialogo-x-service.ts`, `DialogoXService`, `providedIn: 'root'`): es el único sitio que usa `MatDialog`. Tiene un solo método, `open()`, cuyo primer argumento es una `ConfiguracionDialogo` y detrás los argumentos propios del diálogo. Abre el componente con `width` `configuracion.width ?? '480px'`, `maxWidth` `configuracion.maxWidth ?? '90vw'` (siempre en `vw`), `ariaLabel` el título y `autoFocus: 'dialog'`.

Para abrirlo, la página inyecta el servicio del diálogo, nunca `MatDialog`, y llama a `open()`. `MatDialog` es `providedIn: 'root'`, así que no hay que declarar ningún provider.

### `DialogoConfirmar`

`shared/ui/dialogos/dialogo-confirmar/` (`dialogo-confirmar.ts`, `dialogo-confirmar.html` y `dialogo-confirmar-service.ts`) es el de la página de clase de diálogos, sección «Ejemplo: Confirmar», copiado sin cambios. Pregunta antes de una acción que no tiene vuelta atrás:

```ts
const aceptado = await inject(DialogoConfirmarService).open({ titulo: 'Borrar tarea' }, 'No se podrá recuperar.');
```

- Pinta el texto y los botones «Cancelar» (`[mat-dialog-close]="false"`) y «Aceptar» (`matButton="filled"`, `[mat-dialog-close]="true"`), y se abre con `role: 'alertdialog'`.
- `open()` devuelve una `Promise<boolean>`: `true` solo con «Aceptar»; «Cancelar», la ×, Escape o un clic en el fondo dan `false`.
- Los botones llevan las clases `l-flex…` del sistema de diseño, que todavía no existen: hasta entonces no van alineados a la derecha.

Hoy ninguna página abre un diálogo: `Dialogo` y `DialogoConfirmar` están listos, pero no los usa nadie, así que el build los deja fuera del bundle.

## Las peticiones al servidor: `api/`

`cliente/src/app/api/` tiene un servicio por controlador del servidor, con el nombre del controlador y el sufijo `Api`:

- `api/api.ts`: `API_BASE_URL` (`http://localhost:8080`), `apiUrl(ruta)`, que le pone delante la base a una ruta que empieza por `/`, y `mensajesError(error)`, que saca de un `HttpErrorResponse` el `detail` de Problem Details (`[detail]`, o `[]` si no hay).
- `api/tareas/tareas-api.ts`: `TareasApi`, las peticiones a `/tareas`. Sus modelos están al lado: `Tarea` en `api/tareas/tarea.model.ts` y `ResumenTareas` (lo que devuelve `GET /tareas/resumen`) en `api/tareas/resumen-tareas.model.ts`.
- `api/health/health-api.ts`: `HealthApi`, el `GET /health`, que devuelve texto.

Los servicios son `@Injectable({ providedIn: 'root' })`, usan `HttpClient` y devuelven el `Observable` sin suscribirse ni tratar los errores: qué se hace con la respuesta o con el error lo decide quien llama. Las URLs se construyen siempre con `apiUrl()`.

Ninguna página ni componente usa `HttpClient`: inyectan el servicio de `api/` que necesitan (la lista de tareas, `TareasApi` y `HealthApi`), se suscriben y tratan ellos el error. El mensaje de error que se enseña sale de `mensajesError(err)[0] ?? ''`.

## Estilos globales

### Qué se carga y en qué orden

El array `styles` de `cliente/angular.json` es el mismo en `build` y en `test`:

1. `@angular/material/prebuilt-themes/azure-blue.css`: el tema precompilado de Material. Solo declara las variables `--mat-sys-*` en `html` y no pinta nada (ADR-02 de [ADR.md](ADR.md)).
2. `src/styles.scss`: el SASS global. Solo tiene `@use` de los ficheros de `src/styles/`; no se escriben reglas en él.

### `src/styles/`

- `s02_vendor/material/_dialog.scss`: ajusta el contenedor de `MatDialog` con `mat.dialog-overrides` (forma, color y sombra) usando los tokens `--mlt-sys-*` del sistema de diseño. Es el de la página de clase de diálogos, copiado sin cambios.

El resto del sistema de diseño (sus tokens `--mlt-sys-*` y su tema de Material) no está todavía en el cliente. Mientras tanto esas variables no tienen valor y Material usa las suyas.

## La fuente de los iconos

`cliente/src/index.html` carga Material Icons de Google Fonts con un `<link>` en el `<head>`, para que `<mat-icon>` se vea como icono y no como texto (ADR-03 de [ADR.md](ADR.md)). El build de producción incrusta esa hoja, así que `npm run build` necesita red (ver [Desarrollo](/comun/desarrollo.md)).
