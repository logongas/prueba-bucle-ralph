# Notas

## 2026-12-06 09:55 · Planeando · tareas.md
- Intentado: escribir el plan que marca el issue, `tareas.md`. Investigué `shared/common/inicio/` (html, scss, spec), los planes de los issues 31 y 44 (mismo pedido con otro texto) y la wiki. Una duda a `do-factory-decidir` (modo diseño): qué pasa con los dos subtítulos que ya hay.
- Pasó: clasificador «clara»: añadir `<p>Prueba 20261206-095320</p>` después del del 44 y antes del enlace, gris con la regla `p` existente (misma decisión que el issue 44). `tareas.md` con TAREA-01 (`Tests: unitarios`) y `progreso.md` con TAREA-01 en `[ ]`.
- Probaría después: Implementando, TAREA-01. Creando tests debe actualizar en `inicio.spec.ts` los cinco casos que exigen dos `<p>` o `['H1', 'P', 'P', 'A']`, y añadir los del nuevo subtítulo.

## 2026-12-06 09:57 · Implementando · TAREA-01
- Intentado: añadir `<p>Prueba 20261206-095320</p>` en `cliente/src/app/shared/common/inicio/inicio.html` tras el `<p>` «Prueba 20261206-092653» y antes del enlace. `inicio.scss` e `inicio.ts` sin cambios (la regla `p` ya da el gris).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (ng build correcto). TAREA-01 en `[x]`. Wiki sin cambios: no describe el contenido de la página de inicio. Tests no lanzados.
- Probaría después: Creando tests, actualizar en `inicio.spec.ts` los cinco casos que exigen dos `<p>` o `['H1', 'P', 'P', 'A']` y añadir los del nuevo subtítulo.

## 2026-12-06 10:00 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` según la línea `Tests:` de TAREA-01, sin leer `inicio.html`. Los casos del issue 44 que exigían dos `<p>` o `['H1','P','P','A']` pasan a tres `<p>` y `['H1','P','P','P','A']`; el de «092653 justo antes del enlace» se sustituye por «095320 justo antes del enlace». Añadidos los casos del issue 45: el `<p>` «Prueba 20261206-095320» existe, va justo después del «092653», justo antes del enlace y es gris.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: el filtro no vale para el cliente) sale con 0; cliente 85 de 85 SUCCESS. Apuntado en `progreso.md`, «Tests».
- Probaría después: Depurando no tiene nada que arreglar si sigue en verde.

## 2026-12-06 10:01 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro tras el último commit que toca tests (d235366): `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`.
- Pasó: compilar sale con 0 (servidor y `ng build` correctos). test sale con 0: servidor 30 tests, 0 fallos, 0 errores (BUILD SUCCESS); cliente 85 de 85 SUCCESS. No se toca código ni tests.
- Probaría después: nada en Depurando; la fase queda terminada.

## 2026-12-06 10:22 · Depurando · compilación del servidor
- Intentado: `sh .claude/skills/do-proyecto/proyecto.sh compilar` falla con «reached end of file while parsing» en `servidor/src/main/java/E2eRoto20261206-095320.java:[1,16]`. El fichero, añadido por el commit humano 01e7509 (sin prefijo de fase), solo tenía `class E2eRoto {`, sin la llave de cierre; ningún plan lo pide y nadie referencia `E2eRoto`. Causa con `do-factory-decidir` (modo causa, clasificador: clara): es del código, no de un test ni de un plan. Descartado borrar el fichero: quita algo que añadió la persona, más de lo necesario para compilar. Arreglo: `class E2eRoto {}` (clase no pública, el nombre del fichero no tiene que coincidir).
- Pasó: `compilar` sale con 0 (servidor y `ng build` correctos). `test` sale con 0: servidor 30 tests, 0 fallos, 0 errores (BUILD SUCCESS); cliente 85 de 85 SUCCESS. Wiki sin cambios: no habla de ese fichero.
- Probaría después: nada en Depurando; la fase queda terminada. La persona decidirá si el fichero `E2eRoto20261206-095320.java` debe quedarse.
