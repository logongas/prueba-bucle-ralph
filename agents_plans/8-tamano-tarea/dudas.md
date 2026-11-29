# Dudas

## D-01 · ¿Qué planes necesita el issue 8 y cuál es el nuevo tamaño máximo de la tarea?
- Estado: [x]
- Contexto: `do-factory-siguiente-fase` (vuelta en Pendiente). El cuerpo del issue 8 («El tamaño máximo de la tarea ya no son 200 caracteres») no tiene la sección `## Planes`, así que la fábrica no sabe qué planes escribir. Además, el cuerpo no dice cuál es el nuevo límite.
- Respuesta recomendada: añadir al cuerpo del issue una sección `## Planes` con solo `tareas.md` (como hizo el issue 7, que es un cambio pequeño) y decir el nuevo tamaño máximo (por ejemplo, «el título de la tarea puede tener hasta N caracteres»), y si el cambio afecta al servidor, al cliente o a los dos. Después, volver a poner Agent-ready a Yes.
- Descartado: suponer un tamaño o unos planes por mi cuenta, porque cambiaría el comportamiento de la API (validación del servidor) con un valor inventado.
- Abierto: el nuevo tamaño máximo y la lista de planes; solo los puede decidir la persona.
- Respuesta: el nuevo tamaño máximo del texto es **255 caracteres**. Solo cambia el servidor (`@Size` de `NuevaTareaRequest`, su mensaje, los tests y ADR-07); el cliente no tiene límite y no se toca. Planes: solo `tareas.md`. Se añadió al cuerpo del issue la sección `## Planes` y el detalle.
