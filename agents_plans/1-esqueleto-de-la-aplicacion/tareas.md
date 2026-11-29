---
type: plan
title: Tareas del esqueleto de la aplicación
description: Pasos de implementación para los criterios ESC-01 a ESC-07 de spec.md.
sources:
  - resource: spec.md
revisado-contra: 3ba58a8586208c126c7232b168af4326111aae96
---

# Tareas del esqueleto de la aplicación

Pasos ordenados para construir el esqueleto mínimo que cumple los criterios ESC-01 a ESC-07.

## Intención

Descomponer el trabajo en unidades pequeñas que una vuelta de implementación pueda completar, con los tests claros para que las fases de tests y depuración sepan qué verificar.

## Contexto

Véase spec.md: el proyecto es una lista de tareas sin base de datos, con un servidor Spring Boot y un cliente Angular. Ninguna tarea incluye funcionalidades de negocio; solo crean el esqueleto mínimo.

## Tareas

### TAREA-01 · Proyecto Spring Boot con el wrapper de Maven

Tests: no

Crear `servidor/` con un proyecto Spring Boot (Java 25, Maven wrapper). `cd servidor && ./mvnw -q compile` termina con `BUILD SUCCESS` sin Maven instalado; `./mvnw test` también pasa con la suite inicial.

**Cubre**: ESC-01, ESC-02 (suite inicial)

### TAREA-02 · Endpoint de vida

Tests: API

Añadir en `servidor/` un controlador REST `GET /health` que devuelve HTTP 200 y `{"status":"ok"}`. Sin Actuator (ver Decisiones en spec.md).

**Cubre**: ESC-03, ESC-04

### TAREA-03 · Proyecto Angular

Tests: no

Crear `cliente/` con un proyecto Angular. `cd cliente && npm install && npm start` levanta el servidor de desarrollo en `http://localhost:4200` usando el Angular CLI de `node_modules`, sin Angular CLI global.

**Cubre**: ESC-05

### TAREA-04 · Pantalla mínima con estado del servidor

Tests: no

Modificar el componente raíz del cliente para que llame a `GET http://localhost:8080/health` al arrancar y muestre la respuesta en pantalla (`{"status":"ok"}` o equivalente). Configurar CORS en el servidor para permitir peticiones desde `http://localhost:4200`.

**Cubre**: ESC-06

### TAREA-05 · Página de wiki de desarrollo

Tests: no

Crear `agents_wiki/comun/desarrollo.md` con `type: tecnico` y las órdenes exactas para compilar (`cd servidor && ./mvnw -q compile`), pasar los tests (`cd servidor && ./mvnw test`), arrancar el servidor (`cd servidor && ./mvnw spring-boot:run`) y el cliente (`cd cliente && npm start`).

**Cubre**: ESC-07

## Decisiones

Ninguna propia de este plan. Las decisiones de diseño (endpoint propio sin Actuator) están en spec.md.

## Documentación

- `agents_wiki/comun/desarrollo.md` — se crea en TAREA-05.

## Dudas

Ninguna.

## Descartado

Nada.

## Fuera de alcance

- Tests unitarios del cliente (spec.md, «Fuera de alcance»).
- Tests del componente Angular.
