---
type: tecnico
description: "Cómo está hecho el cliente Angular: Angular 21 con Material 21, los estilos globales (tema precompilado de Material y styles.scss con el SASS de src/styles/) y la fuente de los iconos"
tags: []
---

# Arquitectura del cliente

El cliente está en Angular 21 y usa Angular Material 21 (ADR-01 de [ADR.md](ADR.md)), instalado sin `ng add`: no hay Roboto ni la clase `mat-typography` en el `<body>`.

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
