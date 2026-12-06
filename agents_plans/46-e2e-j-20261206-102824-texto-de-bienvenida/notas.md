# Notas

## 2026-12-06 10:30 · Planeando · tareas.md
- Intentado: escribir el plan que marca el issue, `tareas.md`. Investigué `shared/common/inicio/` (html, scss, spec), los planes de los issues 44 y 45 (mismo pedido con otro texto) y la wiki. Una duda a `do-factory-decidir` (modo diseño): qué pasa con los tres subtítulos que ya hay.
- Pasó: clasificador «clara»: añadir `<p>Prueba 20261206-102824</p>` después del del issue 45 y antes del enlace, gris con la regla `p` existente (misma decisión que los issues 44 y 45). `tareas.md` con TAREA-01 (`Tests: unitarios`) y `progreso.md` con TAREA-01 en `[ ]`.
- Probaría después: Implementando, TAREA-01. Creando tests debe actualizar en `inicio.spec.ts` los siete casos que exigen tres `<p>` o `['H1', 'P', 'P', 'P', 'A']`, y añadir los del nuevo subtítulo.

## 2026-12-06 10:31 · Implementando · TAREA-01
- Intentado: añadir `<p>Prueba 20261206-102824</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, después del `<p>Prueba 20261206-095320</p>` y antes del enlace. `inicio.scss` e `inicio.ts` sin tocar (la regla `p` ya da el gris).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (servidor y cliente compilan). Tests no lanzados. Wiki sin cambios: el plan dice que no describe el contenido de la página de inicio y no hay candidatas a ADR. TAREA-01 en `[x]`.
- Probaría después: Creando tests, actualizar en `inicio.spec.ts` los siete casos que exigen tres `<p>` o `['H1', 'P', 'P', 'P', 'A']` y añadir los del nuevo subtítulo.

## 2026-12-06 10:40 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` sin leer `inicio.html` ni `inicio.scss` (solo la firma de `Inicio`). Los casos de tres `<p>` y de `['H1','P','P','P','A']` pasan a cuatro `<p>` y `['H1','P','P','P','P','A']`; los que exigían `parrafos.length` 3 ahora piden 4; el «justo antes del enlace» del issue 45 pasa al nuevo subtítulo. Añadidos los casos del issue 46: texto exacto «Prueba 20261206-102824», justo después del «Prueba 20261206-095320», justo antes del enlace y gris `rgb(128, 128, 128)`.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: el filtro solo vale para el servidor) sale con 0: el cliente da TOTAL: 88 SUCCESS y el servidor pasa. Apuntado en `progreso.md`, «Tests».
- Probaría después: Depurando no tiene nada que arreglar; el issue puede pasar a verificación.

## 2026-12-06 10:36 · Depurando · nada que hacer
- Intentado: `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`, sin filtro, después del commit 8444947.
- Pasó: los dos salen con 0. Servidor: Tests run: 30, Failures: 0, Errors: 0. Cliente: TOTAL: 88 SUCCESS. No se toca código ni tests.
- Probaría después: nada de Depurando; el issue puede pasar a verificación.

## 2026-12-06 10:42 · Depurando · nada que hacer
- Intentado: tras el merge de `developer` (a7f5090, trae 8cfc51d) y el commit de la persona 05fc67f, que solo tocan `e2e/20261206-102824-j.txt` (sin marcas de conflicto en ningún fichero), `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`, sin filtro.
- Pasó: los dos salen con 0. Servidor: Tests run: 30, Failures: 0, Errors: 0, Skipped: 0 (BUILD SUCCESS). Cliente: TOTAL: 88 SUCCESS. No se toca código ni tests.
- Probaría después: nada de Depurando; el issue puede volver a verificación y cierre.
