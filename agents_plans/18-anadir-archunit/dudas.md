# Dudas

## D-01 · ¿Qué planes necesita el issue? Falta la sección `## Planes`
- Estado: [x]
- Contexto: `do-factory-siguiente-fase` (issue en Pendiente, sin carpeta ni informes) ha leído el cuerpo del issue y no tiene la sección `## Planes` que la fábrica usa para saber qué planes escribir. Tiene una sección `## Plan` (en singular) que dice: «Solo es necesario el plan de "tareas" porque es muy sencillo». La intención parece clara (solo `tareas.md`), pero las fases leen literalmente `## Planes`, y la fábrica no interpreta otro encabezado.
- Opciones:
  - [x] Edito el cuerpo del issue: cambio `## Plan` por `## Planes` y dejo la lista con `tareas.md` (recomendada)
  - [ ] Los planes son `spec.md` y `tareas.md` (lo añado yo en `## Planes`)
  - [ ] Otra: la escribo en un comentario `D-01: ...`
- Respuesta recomendada: editar el encabezado a `## Planes` con solo `tareas.md`, porque es lo que ya dice el issue y el cambio no pide ninguna decisión nueva. Después de editarlo, marca la casilla y mueve la tarjeta a Respondido.
- Descartado: que la fábrica dé por buena `## Plan` como si fuera `## Planes`, porque los skills de fase leen el nombre exacto y cada uno podría interpretarlo distinto.
- Abierto: la fábrica no puede editar el cuerpo del issue ni decidir qué planes quiere la persona. Si la respuesta es otra distinta de solo `tareas.md`, tiene que decirla ella.
- Respuesta: la persona ha editado el cuerpo del issue: ahora tiene `## Planes` con solo `tareas.md` (desde GitHub, logongas).
