# Notas

## 2026-12-14 20:30 · Planeando · tareas.md (nuevo)
- Intentado: escribir tareas.md, el único plan marcado. El título del issue («Prueba de lista tareas») y la descripción («Mi lista de tareas (Pruebas)») piden textos distintos. Se llevó a do-factory-decidir en modo diseño. El clasificador la dio por no clara; de los razonadores y refutadores solo sobrevivió la descripción.
- Pasó: una tarea, TAREA-01, que cambia el `<h1>` de `tarea-listado.html` de «Mi lista de tareas» a «Mi lista de tareas (Pruebas)». Creados tareas.md y progreso.md. Se espera que caigan dos casos del bloque «Issue 88 · TAREA-01» de `tarea-listado.spec.ts`.
- Probaría después: implementar TAREA-01 y que Creando tests actualice el bloque del issue 88.

## 2026-12-14 20:34 · Implementando · TAREA-01 · El `<h1>` de la lista dice «Mi lista de tareas (Pruebas)»
- Intentado: cambiar la primera línea de `cliente/src/app/features/tarea/paginas/tarea-listado/tarea-listado.html` a `<h1>Mi lista de tareas (Pruebas)</h1>`, sin tocar nada más. Wiki sin cambios: no cuenta los textos de las páginas (lo dice el plan y se ha comprobado con grep).
- Pasó: `sh .claude/skills/do-software-factory-build/proyecto.sh compilar` sale con 0 (servidor y cliente). Tests no ejecutados; se espera que caigan los dos casos del bloque «Issue 88 · TAREA-01» de `tarea-listado.spec.ts` que esperan «Mi lista de tareas».
- Probaría después: Creando tests para TAREA-01, actualizando el bloque del issue 88.

## 2026-12-14 20:40 · Creando tests · tarea-listado.spec.ts (bloque «Issue 89 · TAREA-01») · TAREA-01
- Intentado: añadir a `tarea-listado.spec.ts` el bloque «Issue 89 · TAREA-01» (caja negra sobre el DOM: texto exacto «Mi lista de tareas (Pruebas)», ya no «Mi lista de tareas», primer elemento y único `<h1>`), y quitar del bloque «Issue 88 · TAREA-01» los dos casos que esperaban el texto antiguo, con un comentario que lo explica (como hizo el issue 88 con el bloque del issue 14). Apuntados en progreso.md, «Tests» y «Tests borrados».
- Pasó: `sh .claude/skills/do-software-factory-build/proyecto.sh test` (sin filtro: los del cliente no se filtran) sale con 0; cliente TOTAL: 130 SUCCESS, servidor sin fallos.
- Probaría después: nada; TAREA-01 tiene sus tests.

## 2026-12-14 20:39 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro después de ae0af99: `sh .claude/skills/do-software-factory-build/proyecto.sh compilar` y `sh .claude/skills/do-software-factory-build/proyecto.sh test`.
- Pasó: las dos salen con 0. Compila servidor y cliente (Application bundle generation complete). Servidor: Tests run: 45, Failures: 0, Errors: 0. Cliente: TOTAL: 130 SUCCESS. No se ha tocado código ni tests.
- Probaría después: nada; el issue queda con todo compilando y todos los tests pasando.
