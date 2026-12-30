---
description: GET /health devuelve también la parte y la versión, en dos fases.
---

# La parte y la versión en /health

Plan pequeño, con dos fases, para probar agent-cloud. Se borra después.

## Intención

La respuesta de `GET /health` del servidor lleva además la parte, `"parte": "servidor"`, y la versión de la API,
`"version": "1"`. Lo que ya devuelve no cambia.

## Fases

1. [tareas-001.md](tareas-001.md): la parte.
2. [tareas-002.md](tareas-002.md): la versión y la wiki.
