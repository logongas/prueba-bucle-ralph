---
description: Escenario ESC-01 (añadir una tarea), del que salen el guion y el test e2e con su vídeo.
---

# Escenarios de la lista de tareas

```escenario
ESC-01 · Añadir una tarea
  tipo: feliz
  partida: la tarea «Comprar pan» no está en la lista
  pasos:
    1. Abre la aplicación
    2. Pulsa «Lista de tareas»
    3. Escribe «Comprar pan» en «Escribe una tarea nueva»
    4. Pulsa «Añadir tarea»
    5. Recarga la página
  espera:
    - Tras añadirla, ve «Comprar pan» en la lista, sin marcar como hecha
    - Tras añadirla, el campo «Escribe una tarea nueva» queda vacío
    - Tras recargar, «Comprar pan» sigue en la lista
```
