## 2026-12-06 12:55 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan que pide el issue. Parte del issue y del código de `cliente/src/app/shared/common/inicio/`, y sigue el plan del issue 63.
- Pasó:
  - Hay una sola tarea, TAREA-01: añadir `<p>Conflicto 20261206-124936</p>` después del `<p>` «Red 20261206-122813» y antes del enlace.
  - La duda de dónde ponerlo la resolvió `do-factory-decidir` (clasificador: clara, opción a, como en los issues 44 a 63).
  - Se crea `progreso.md` con TAREA-01 en `[ ]`.
- Probaría después: Implementando hace TAREA-01. Caerán trece casos de `inicio.spec.ts` (los que exigen seis `<p>` o que «Red» vaya justo antes del enlace), y los actualizará Creando tests o Depurando. El título del issue habla de «conflicto»: puede que otro issue toque `inicio.html` a la vez y la fusión con `developer` dé conflicto. Eso lo resuelve Fusionando.

## 2026-12-06 12:53 · Implementando · TAREA-01 · Séptimo subtítulo gris en la página de inicio
- Intentado: añadir `<p>Conflicto 20261206-124936</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, después del `<p>` «Red 20261206-122813» y antes del enlace, como pide TAREA-01.
- Pasó:
  - Hecho. `inicio.scss` e `inicio.ts` no cambian: la regla `p { color: gray; }` ya lo pone gris.
  - `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (servidor y `ng build` del cliente).
  - La wiki no cambia: no describe el contenido de la página de inicio, y el plan no tiene candidatas a ADR.
  - No se han lanzado los tests: se esperan trece casos caídos de `inicio.spec.ts` (los que exigen seis `<p>`).
- Probaría después: Creando tests escribe los casos de TAREA-01 y actualiza los trece de `inicio.spec.ts` que caen.

## 2026-12-06 12:58 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` para TAREA-01 sin leer `inicio.html`, solo con el plan.
- Pasó:
  - Los casos que exigían seis `<p>` pasan a siete; el de elementos pasa a `H1`, siete `P` y `A`; el de «hay exactamente…» comprueba también el séptimo texto.
  - El caso «Red 20261206-122813 va justo antes del enlace» se quita: pasa al nuevo subtítulo.
  - Casos nuevos del issue 64: el `<p>` «Conflicto 20261206-124936» existe una vez, va justo después de «Red 20261206-122813», justo antes del enlace y es gris `rgb(128, 128, 128)`.
  - `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: un `.spec.ts` no vale como filtro) sale con 0: cliente 97 SUCCESS, servidor 30 tests, 0 fallos.
- Probaría después: nada en Creando tests; Depurando no debería tener nada que arreglar.

## 2026-12-06 13:00 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro, después del commit 2604d55 (`inicio.spec.ts`).
- Pasó:
  - `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0: el servidor compila y `ng build` del cliente termina con «Application bundle generation complete».
  - `sh .claude/skills/do-proyecto/proyecto.sh test` sale con 0: cliente, TOTAL: 97 SUCCESS; servidor, 30 tests, 0 fallos, 0 errores, BUILD SUCCESS.
  - No se toca código ni tests.
- Probaría después: nada en Depurando; el issue queda listo para la verificación.

## 2026-12-06 13:04 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro después del merge 1bf56b8 (trae `developer` en 5b36978) y de la resolución del conflicto en cec0336 (`e2e/20261206-124936-j.txt`).
- Pasó:
  - `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0: el servidor compila y `ng build` del cliente termina con «Application bundle generation complete».
  - `sh .claude/skills/do-proyecto/proyecto.sh test` sale con 0: cliente, TOTAL: 97 SUCCESS; servidor, 30 tests, 0 fallos, 0 errores, BUILD SUCCESS.
  - El merge solo toca `e2e/20261206-124936-j.txt`, que no es código ni tests. No se toca nada.
- Probaría después: nada en Depurando; el issue queda listo para la verificación.
