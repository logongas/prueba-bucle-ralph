---
type: decision
description: "Decisiones del cliente Angular: la versión de Angular"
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
