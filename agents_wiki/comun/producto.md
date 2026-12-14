---
type: intencion
description: Para qué sirve la lista de tareas, para quién y qué se puede hacer con ella
tags: []
---

# Producto

Una lista de tareas personal, pequeña a propósito: su razón de ser es servir de banco de pruebas a la fábrica de software del repositorio (`factory/`), no la aplicación en sí.

- **Para quién.** Una sola persona, sin usuarios ni inicio de sesión.
- **Qué se puede hacer.** Añadir una tarea, ver la lista de tareas, completar una tarea, borrar una tarea y ver cuántas tareas lleva completadas («Llevas N completadas» debajo de la lista, con el recuento que da el servidor). Cada capacidad se construye en su propio issue.
- **Datos.** Las tareas viven en la memoria del servidor: al pararlo se pierden. No hay base de datos.
- **Partes.** Un servidor con una API REST y un cliente web que la usa.
