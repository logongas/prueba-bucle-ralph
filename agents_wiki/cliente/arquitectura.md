---
type: tecnico
description: "Cómo está hecho el cliente Angular: Angular 21 con Material 21, los servicios de api/ que hacen las peticiones al servidor, los estilos globales (tema precompilado de Material y styles.scss con el SASS de src/styles/) y la fuente de los iconos"
tags: []
---

# Arquitectura del cliente

El cliente está en Angular 21 y usa Angular Material 21 (ADR-01 de [ADR.md](ADR.md)), instalado sin `ng add`: no hay Roboto ni la clase `mat-typography` en el `<body>`.

## Las peticiones al servidor: `api/`

`cliente/src/app/api/` tiene un servicio por controlador del servidor, con el nombre del controlador y el sufijo `Api`:

- `api/api.ts`: `API_BASE_URL` (`http://localhost:8080`), `apiUrl(ruta)`, que le pone delante la base a una ruta que empieza por `/`, y `mensajesError(error)`, que saca de un `HttpErrorResponse` el `detail` de Problem Details (`[detail]`, o `[]` si no hay).
- `api/tareas/tareas-api.ts`: `TareasApi`, las peticiones a `/tareas`. Su modelo, `Tarea`, está en `api/tareas/tarea.model.ts`.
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
