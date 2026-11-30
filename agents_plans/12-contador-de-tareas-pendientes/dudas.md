# Dudas

## D-01 · ¿Qué texto muestra el contador cuando no queda ninguna tarea pendiente?
- Estado: [x]
- Contexto: el contador existente muestra «N/M tareas» (N pendientes, M total). Con tareas pero todas completadas sale «0/M tareas». El issue dice que el texto exacto en ese caso lo decide la persona. Con la lista vacía se muestra «No hay tareas» y no aplica.
- Opciones:
  - [x] «¡Todo hecho!» — sustituye al contador cuando hay tareas y todas están completadas (recomendada)
  - [ ] «0/M tareas» — se deja como está, sin texto especial
  - [ ] «No queda ninguna tarea pendiente» — frase explícita en lugar del contador
  - [ ] Otra: la escribo en un comentario `D-01: ...`
- Respuesta recomendada: «¡Todo hecho!», porque es corto y distingue el caso de «0/M tareas», aunque la elección es de gusto.
- Descartado: nada.
- Abierto: el texto exacto, que decide la persona según el issue.
- Respuesta: «¡Todo hecho!»: sustituye al contador cuando hay tareas y todas están completadas. (desde GitHub, logongas)
