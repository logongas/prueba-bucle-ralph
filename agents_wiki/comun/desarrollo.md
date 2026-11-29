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

## Compilar el cliente

```
cd cliente && npm run build
```

## Arrancar el cliente

```
cd cliente && npm start
```

Levanta el servidor de desarrollo en `http://localhost:4200`.
