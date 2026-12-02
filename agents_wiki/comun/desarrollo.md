---
type: tecnico
description: "Órdenes para compilar, probar y arrancar el servidor y el cliente"
tags: []
---

# Desarrollo

## Compilar

```
cd servidor && ./mvnw -q compile
```

## Pasar los tests

```
cd servidor && ./mvnw test
```

## Arrancar el servidor

```
cd servidor && ./mvnw spring-boot:run
```

Escucha en `http://localhost:8080`.

## Instalar dependencias del cliente

```
cd cliente && npm install
```

El cliente está en Angular 21 y necesita Node `^20.19`, `^22.12` o `>=24` (ADR-01 de [cliente/ADR.md](/cliente/ADR.md)). Las órdenes de `ng` se lanzan con el CLI del proyecto (`npx ng`).

## Compilar el cliente

```
cd cliente && npm run build
```

Necesita red: el build de producción descarga la hoja de Material Icons de `fonts.googleapis.com` para incrustarla en `index.html` (ADR-03 de [cliente/ADR.md](/cliente/ADR.md)).

## Pasar los tests del cliente

```
cd cliente && npx ng test --no-watch --browsers=ChromeHeadless
```

Karma usa Google Chrome sin ventana. En el sandbox de la fábrica ya está instalado y `CHROME_BIN` apunta a él: no hay que instalar ningún navegador.

## Arrancar el cliente

```
cd cliente && npm start
```

Levanta el servidor de desarrollo en `http://localhost:4200`.
