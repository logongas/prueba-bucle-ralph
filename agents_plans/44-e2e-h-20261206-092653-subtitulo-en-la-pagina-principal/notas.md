# Notas

## 2026-12-06 08:30 · Planeando · tareas.md
- Intentado: escribir el plan que marca el issue, `task.md`. Investigué `shared/common/inicio/` (html, scss, spec), el plan del issue 31 (mismo pedido con otro texto) y la wiki del cliente. Dos dudas a `do-factory-decidir` (modo diseño): qué es `task.md` y qué pasa con el subtítulo del 31 que ya hay.
- Pasó: `task.md` se lee como `tareas.md` (clasificador: clara; la plantilla del issue solo ofrece los cuatro planes). El subtítulo: clasificador «no clara»; sustituir el del 31 y ponerlo antes del 31 cayeron en la refutación; quedó en pie añadir `<p>Prueba 20261206-092653</p>` después del del 31 y antes del enlace, gris con la regla `p` existente. `tareas.md` con TAREA-01 (`Tests: unitarios`) y `progreso.md` con TAREA-01 en `[ ]`.
- Probaría después: Implementando, TAREA-01. Creando tests debe actualizar en `inicio.spec.ts` los casos de un único `<p>` y de `['H1', 'P', 'A']`. Si la fábrica sigue diciendo «falta task.md», hay que corregir la casilla del issue a `tareas.md`.

## 2026-12-06 08:32 · Implementando · TAREA-01
- Intentado: añadir `<p>Prueba 20261206-092653</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, después del `<p>` del issue 31 y antes del enlace. `inicio.scss` e `inicio.ts` sin cambios (la regla `p` ya lo pone gris).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (servidor y `ng build` bien). No se lanzaron los tests. Wiki sin cambios: el plan no pide documentación y la wiki no describe el contenido del inicio.
- Probaría después: Creando tests, actualizar en `inicio.spec.ts` los casos de un único `<p>` y de `['H1', 'P', 'A']`, que ahora caerán, y añadir los del nuevo subtítulo.

## 2026-12-06 08:40 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` sin leer `inicio.html`: los casos del issue 31 de `['H1', 'P', 'A']` y de un único `<p>` pasan a `['H1', 'P', 'P', 'A']` y a exactamente dos `<p>` («Prueba 20261206-075140» y luego «Prueba 20261206-092653»); añadidos los del issue 44: el `<p>` del 31 justo tras el `<h1>`, el nuevo después del título, justo tras el del 31, justo antes del enlace y gris `rgb(128, 128, 128)`. Los demás casos (título rojo, enlace, subtítulo del 31 gris y antes del enlace) se quedan.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: el filtro no vale para un `.spec.ts`) sale con 0: servidor 30 tests, BUILD SUCCESS; cliente TOTAL: 82 SUCCESS.
- Probaría después: Depurando no debería tener nada que arreglar; TAREA-01 ya tiene su clase de tests.

## 2026-12-06 08:36 · Depurando · nada que hacer
- Intentado: ejecutar todo tras 892580a: `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`, sin filtro (el motivo nombraba `verificar`, pero el contrato dice que los agentes usan `compilar` y `test`).
- Pasó: los dos salen con 0. Compila servidor y cliente («Application bundle generation complete»). Servidor: Tests run: 30, Failures: 0, Errors: 0, BUILD SUCCESS; cliente: TOTAL: 82 SUCCESS. No se ha tocado código ni tests.
- Probaría después: nada; la fase Depurando queda terminada y el issue listo para que la fábrica lo verifique.
