---
type: decision
description: "Decisiones del servidor Spring Boot: endpoint de vida y configuración"
tags: []
---

# Decisiones del servidor

Cada decisión se explica con su **Contexto**, **Decisión**, **Alternativas descartadas** y **Consecuencias**. Si una decisión cambia, se reescribe aquí; este documento no es un histórico.

## ADR-01 · El endpoint de vida es un controlador REST propio, sin Spring Boot Actuator

**Contexto:** el servidor necesita un endpoint `GET /health` que confirme que está vivo. Spring Boot Actuator lo proporciona sin código extra, pero añade una dependencia y una capa de configuración (habilitación, seguridad, formatos de respuesta) que no hace falta en este esqueleto.

**Decisión:** usar un `@RestController` propio (`HealthController`) que atiende `GET /health` y devuelve HTTP 200 y `{"status":"ok"}`. Sin Actuator.

**Alternativas descartadas:** Spring Boot Actuator (`/actuator/health`): introduce complejidad y dependencias que el esqueleto no necesita.

**Consecuencias:** `HealthController` y su test son los únicos artefactos del endpoint; nada que configurar más allá de la clase.
