## 2026-12-14 19:44 · Planeando · tareas.md (nuevo)
- Intentado: escribir tareas.md, el único plan marcado en el issue.
- Pasó: el único título con el texto «Lista de tareas» es el `<h1>` de `tarea-listado.html` (el inicio tiene «Aplicación educativa de lista de tareas» y un enlace «Lista de tareas»). Una tarea: cambiar ese `<h1>` a «Mi lista de tareas». Creados tareas.md y progreso.md.
- Probaría después: Implementando TAREA-01; cae el caso «el `<h1>` tiene el texto exacto «Lista de tareas»» de `tarea-listado.spec.ts` (bloque Issue 14), que debe actualizar Creando tests o Depurando.
- Visto, no tocado: `inicio.html` acumula párrafos `<p>Prueba ...</p>` de issues e2e anteriores.

## 2026-12-14 19:47 · Implementando · TAREA-01
- Intentado: cambiar la primera línea de `tarea-listado.html` de `<h1>Lista de tareas</h1>` a `<h1>Mi lista de tareas</h1>`, sin tocar nada más.
- Pasó: hecho; `proyecto.sh compilar` sale con 0 (servidor y cliente). La wiki no describe los textos de las páginas: no cambia. Tests no lanzados.
- Probaría después: Creando tests de TAREA-01; actualizar el caso «el `<h1>` tiene el texto exacto «Lista de tareas»» de `tarea-listado.spec.ts` (bloque Issue 14), que ahora cae.

## 2026-12-14 19:55 · Creando tests · tarea-listado.spec.ts · TAREA-01
- Intentado: en `tarea-listado.spec.ts`, quitar el caso obsoleto del bloque Issue 14 que esperaba «Lista de tareas» y añadir el bloque «Issue 88 · TAREA-01»: texto exacto «Mi lista de tareas», ya no «Lista de tareas», primer elemento y único `<h1>`. El enlace «Lista de tareas» del inicio ya lo comprueba `inicio.spec.ts` (no se toca).
- Pasó: `proyecto.sh test` (sin filtro: los del cliente no admiten filtro) sale con 0; cliente TOTAL: 128 SUCCESS.
- Probaría después: nada en esta fase; TAREA-01 tiene sus tests unitarios.

## 2026-12-14 19:52 · Depurando · nada que hacer
- Intentado: `proyecto.sh compilar` y `proyecto.sh test`, sin filtro, sobre 3c23b02.
- Pasó: los dos salen con 0. Servidor: Tests run: 45, Failures: 0, Errors: 0 (BUILD SUCCESS). Cliente: TOTAL: 128 SUCCESS. No se toca nada.
- Probaría después: nada en esta fase; el issue queda listo para cerrar.
