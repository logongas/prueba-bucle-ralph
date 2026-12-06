## 2026-12-06 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan marcado del issue, siguiendo el de los issues 62 y 64 (mismo pedido con otro texto).
- Pasó: una tarea, TAREA-01, que añade `<p>Prueba 20261206-135557</p>` después de «Conflicto 20261206-124936» y antes del enlace en `inicio.html`. La duda de dónde ponerlo la resolvió `do-factory-decidir` (clasificador: clara). Creado `progreso.md` con TAREA-01 en `[ ]`. Quince casos de `inicio.spec.ts` que exigen siete `<p>` caerán al implementarlo: es lo esperado y los actualizará Creando tests o Depurando.
- Probaría después: Implementando TAREA-01.

## 2026-12-06 12:59 · Implementando · TAREA-01 · Octavo subtítulo gris en la página de inicio
- Intentado: añadir `<p>Prueba 20261206-135557</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, después de «Conflicto 20261206-124936» y antes del enlace. `inicio.scss` e `inicio.ts` sin cambios (la regla `p` ya da el gris).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (`ng build` correcto). Tests no lanzados: los casos de `inicio.spec.ts` que exigen siete `<p>` caerán, como dice el plan. Wiki sin cambios: el plan no pide documentación y no hay candidatas a ADR.
- Probaría después: Creando tests para TAREA-01 (actualizar `inicio.spec.ts` a ocho `<p>`).

## 2026-12-06 13:05 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` a lo que pide TAREA-01, sin leer `inicio.html` ni `inicio.scss`: siete `<p>` → ocho; elementos `H1`, ocho `P` y `A`; el caso «va justo antes del enlace» pasa de «Conflicto 20261206-124936» a «Prueba 20261206-135557»; casos nuevos del issue 78 (texto exacto, justo después de «Conflicto 20261206-124936», justo antes del enlace, gris `rgb(128, 128, 128)`).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: no filtra specs del cliente) sale con 0: cliente 100 de 100 SUCCESS, servidor 30 tests, 0 fallos. Apuntado en `progreso.md`, «Tests».
- Probaría después: nada en esta fase; TAREA-01 ya tiene sus tests unitarios.

## 2026-12-06 13:04 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro después de fe398b1 (`sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`).
- Pasó: `compilar` sale con 0 (servidor y `ng build` del cliente correctos). `test` sale con 0: servidor 30 tests, 0 fallos, 0 errores; cliente 100 de 100 SUCCESS (incluido `inicio.spec.ts`). No se ha tocado código ni tests.
- Probaría después: nada; el issue queda listo para verificar.
