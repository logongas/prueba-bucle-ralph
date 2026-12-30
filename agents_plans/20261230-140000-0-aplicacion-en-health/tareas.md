---
description: GET /health devuelve también el nombre de la aplicación.
---

# El nombre de la aplicación en /health

Plan pequeño para probar agent-cloud. Se borra después.

## Intención

`GET /health` del servidor devuelve hoy `{"status": "ok"}`. Se quiere que diga también de qué aplicación es:
`{"status": "ok", "aplicacion": "lista-de-tareas"}`.

## Fuera de alcance

- El cliente y los tests e2e.

## Tareas

- [✅] Añadir el campo `aplicacion` a la respuesta de /health
  En `servidor/src/main/java/com/example/servidor/HealthController.java`, con el valor `lista-de-tareas`. En
  `HealthApiTest`, comprobar también ese campo. Hecho cuando `HealthApiTest` pasa.
- [✅] Actualizar la wiki
  Una frase donde `agents_wiki/servidor/` hable del endpoint de vida.
