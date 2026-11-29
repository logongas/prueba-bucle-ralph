---
type: plan
title: Especificación del esqueleto de la aplicación
description: Qué tiene que hacer el esqueleto y cómo se comprueba.
---

# Especificación del esqueleto de la aplicación

Define los criterios que deben cumplirse para dar por terminado el issue #1 y sobre los que se construirán los issues siguientes.

## Intención

Fijar qué debe ser observable y comprobable al terminar el issue, sin prescribir cómo se implementa. Los criterios los usan las fases de implementación, tests y depuración para saber cuándo está hecho.

## Contexto

El proyecto es una lista de tareas sin base de datos: un servidor Spring Boot con API REST y un cliente Angular. Este issue crea el esqueleto mínimo —sin funcionalidades de negocio— que habilita el trabajo posterior. Los issues que añadan, listen o completen tareas arrancarán de aquí.

La wiki no tiene todavía página de desarrollo; los skills de fábrica la necesitan para saber cómo compilar y arrancar antes de cada vuelta.

## Criterios de aceptación

### ESC-01 · Servidor compila con el wrapper de Maven

`cd servidor && ./mvnw -q compile` termina con `BUILD SUCCESS` sin Maven instalado globalmente; Java 25 está disponible como JDK en el entorno.

### ESC-02 · Tests del servidor pasan

`cd servidor && ./mvnw test` termina con `BUILD SUCCESS` y todos los tests pasan (ninguno falla ni se salta).

### ESC-03 · Endpoint de vida

Con el servidor arrancado, `GET http://localhost:8080/health` devuelve HTTP 200 y cuerpo JSON `{"status":"ok"}`.

### ESC-04 · Test de API del endpoint de vida

Existe al menos un test `@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)` que hace una petición HTTP real a un puerto aleatorio y verifica ESC-03; el test pasa dentro de ESC-02.

### ESC-05 · Cliente Angular arranca sin Angular CLI global

`cd cliente && npm install && npm start` levanta el servidor de desarrollo Angular en `http://localhost:4200`; la orden usa el Angular CLI de `node_modules`, sin necesitar instalación global.

### ESC-06 · Pantalla mínima que muestra el estado del servidor

Con el servidor arrancado (ESC-03) y el cliente corriendo (ESC-05), al abrir `http://localhost:4200` el navegador muestra el resultado de la llamada al endpoint de vida: el texto `{"status":"ok"}` o equivalente. El servidor debe permitir peticiones desde `http://localhost:4200` (CORS).

### ESC-07 · Página de wiki de desarrollo

Existe `agents_wiki/comun/desarrollo.md` con `type: tecnico`; contiene las órdenes exactas para compilar (`./mvnw -q compile`), pasar los tests (`./mvnw test`) y arrancar el servidor (`./mvnw spring-boot:run`) y el cliente (`npm start`).

## Decisiones

### Endpoint propio en lugar de Spring Boot Actuator

- **Contexto.** El issue pide un endpoint mínimo que diga que el servidor está vivo. Spring Boot Actuator expone `/actuator/health` sin código extra pero añade una dependencia y una capa de configuración (habilitación, seguridad, formatos de respuesta) que no hace falta en este esqueleto.
- **Decisión.** Usar un controlador REST propio (`GET /health`) que devuelve HTTP 200 y `{"status":"ok"}`. Sin Actuator.
- **Descartado.** Spring Boot Actuator: introduce complejidad y dependencias que el esqueleto no necesita.
- **Consecuencias.** El controlador y su test son los únicos artefactos del endpoint; nada que configurar más allá de la clase.

## Documentación

- `agents_wiki/comun/desarrollo.md` — se crea en este issue (ESC-07); la crean las tareas de implementación.

## Dudas

Ninguna.

## Descartado

- Spring Boot Actuator como proveedor del endpoint de vida (ver Decisiones).
- Puerto distinto de 8080 para el servidor: 8080 es el default de Spring Boot y no hay razón para cambiarlo en un esqueleto.

## Fuera de alcance

- Las funcionalidades de añadir, listar y completar tareas: van en sus propios issues.
- Base de datos: todo en memoria (lo dice el issue).
- Tests unitarios del cliente (lo dice el issue).
- Autenticación y usuarios.
- CORS como criterio propio independiente: es un requisito de implementación para que ESC-06 funcione, no un comportamiento a verificar por separado.
