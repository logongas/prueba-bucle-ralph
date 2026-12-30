---
description: El estado que devuelve GET /health pasa de ok a vivo, sin tocar los tests.
---

# El estado de /health es «vivo»

Plan pequeño para probar que agent-cloud repara los tests. Se borra después.

## Intención

El valor de `status` en la respuesta de `GET /health` del servidor pasa de `ok` a `vivo`: es un cambio de
comportamiento pedido.

## Decisiones

- **Los tests no se tocan ni se pasan en este plan**: `HealthApiTest`, que espera `ok`, va a fallar, y lo actualiza
  después la reparación de los tests. Que falle no es un motivo para dar la tarea por mala.

## Tareas

- [ ] Cambiar el valor de `status` a `vivo` en `HealthController`
  Solo esa línea de `servidor/src/main/java/com/example/servidor/HealthController.java`. La wiki no cambia.
