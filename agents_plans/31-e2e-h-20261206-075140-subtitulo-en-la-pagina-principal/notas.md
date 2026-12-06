# Notas

## 2026-12-06 07:55 · Planeando · tareas.md
- Intentado: escribir `tareas.md`, el único plan marcado en el issue. Investigué `shared/common/inicio/` (html, scss, ts y spec), el `tareas.md` del issue 23 (título rojo) y la wiki del cliente. Pasé las dudas (qué elemento y qué gris) a `do-factory-decidir` en modo diseño.
- Pasó: el clasificador lo vio claro: `<p>Prueba 20261206-075140</p>` entre el `<h1>` y el enlace, con `p { color: gray; }` en `inicio.scss` (coherente con el `red` del 23; los tokens `--mlt-sys-*` no tienen valor). `tareas.md` escrito con TAREA-01 (`Tests: unitarios`) y `progreso.md` creado con TAREA-01 en `[ ]`. El Contexto avisa de que caerá el caso de `inicio.spec.ts` que exige solo `['H1', 'A']`.
- Probaría después: Implementando, TAREA-01. Después, Creando tests debe actualizar ese caso de `inicio.spec.ts` y comprobar el `<p>` (texto exacto, entre el título y el enlace, color `rgb(128, 128, 128)`).

## 2026-12-06 07:56 · Implementando · TAREA-01
- Intentado: añadir `<p>Prueba 20261206-075140</p>` entre el `<h1>` y el enlace en `inicio.html` y `p { color: gray; }` en `inicio.scss`, tal como dice el plan; `inicio.ts` sin tocar.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (servidor y cliente compilan; «Application bundle generation complete»). TAREA-01 marcada `[x]`. La wiki no cambia: no describe el contenido de la página de inicio. Tests no lanzados.
- Probaría después: Creando tests, actualizar el caso de `inicio.spec.ts` que exige solo `['H1', 'A']` y comprobar el `<p>` (texto, posición y color `rgb(128, 128, 128)`).

## 2026-12-06 07:58 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `inicio.spec.ts` (la clase de tests unitarios de `Inicio`) según `tareas.md`, sin leer `inicio.html` ni `inicio.scss`: el caso de solo `['H1', 'A']` pasa a `['H1', 'P', 'A']`, y casos nuevos para un único `<p>` con el texto exacto «Prueba 20261206-075140», que va después del `<h1>` y antes del enlace, y con color calculado `rgb(128, 128, 128)`. Los casos del issue 23 (título rojo, enlace) se quedan.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: un `.spec.ts` no vale como filtro) sale con 0: servidor 30 tests, BUILD SUCCESS; cliente TOTAL: 77 SUCCESS. Apuntado en `progreso.md`, «Tests».
- Probaría después: nada en Creando tests; TAREA-01 era la única unidad que pedía tests.

## 2026-12-06 07:59 · Depurando · nada que hacer
- Intentado: ejecutar todo sin filtro tras el último commit de tests (9f27f86): `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`.
- Pasó: `compilar` sale con 0 (servidor compila; cliente «Application bundle generation complete»). `test` sale con 0: servidor 30 tests, 0 fallos, 0 errores, BUILD SUCCESS; cliente TOTAL: 77 SUCCESS. No se toca código ni tests.
- Probaría después: nada; la fase Depurando queda terminada.
