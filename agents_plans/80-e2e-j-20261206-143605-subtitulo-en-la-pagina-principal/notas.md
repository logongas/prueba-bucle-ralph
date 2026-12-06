## 2026-12-06 14:40 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan que pide el issue, siguiendo el del issue 79 y el estado actual de `cliente/src/app/shared/common/inicio/`.
- Pasó: una tarea, TAREA-01, que añade `<p>Prueba J 20261206-143605</p>` tras el de «Prueba I 20261206-141051» y antes del enlace; sin CSS nuevo. La duda de dónde ponerlo ya estaba resuelta por los issues anteriores. Creado `progreso.md` con TAREA-01 en `[ ]`. Se avisa de que 19 casos de `inicio.spec.ts` (los que exigen nueve `<p>`) caerán.
- Probaría después: Implementando, TAREA-01; luego Creando tests actualiza los casos de nueve `<p>` a diez.

## 2026-12-06 14:39 · Implementando · TAREA-01 · Décimo subtítulo gris en la página de inicio
- Intentado: añadir `<p>Prueba J 20261206-143605</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, tras el de «Prueba I 20261206-141051» y antes del enlace, sin tocar `inicio.scss` ni `inicio.ts`.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (build del cliente correcto). Tests no lanzados: se esperan los 19 casos de `inicio.spec.ts` que exigen nueve `<p>` en rojo. Wiki sin cambios (el plan no pide ninguno y no describe el contenido del inicio).
- Probaría después: Creando tests, actualizar `inicio.spec.ts` a diez `<p>` con «Prueba J 20261206-143605» justo antes del enlace.

## 2026-12-06 14:45 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` a diez `<p>`: elementos `H1`, diez `P` y `A`; los diez textos en orden; los casos «justo después» y «gris» con diez `<p>`; el caso «justo antes del enlace» pasa de «Prueba I 20261206-141051» a «Prueba J 20261206-143605»; cuatro casos nuevos del issue 80 (existe, va justo después de «Prueba I», justo antes del enlace, gris).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: el filtro solo vale para el servidor) sale con 0; el cliente, 106 de 106 en verde.
- Probaría después: Depurando, si queda algo; si no, el issue está terminado.

## 2026-12-06 14:48 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro tras la fusión de `developer` (9cd391e) y la resolución a mano del conflicto en `e2e/20261206-143605-j.txt` (3e7abb5).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0; `sh .claude/skills/do-proyecto/proyecto.sh test` sale con 0: servidor 30 tests, 0 fallos; cliente 106 de 106 SUCCESS. No se toca nada.
- Probaría después: nada; el issue puede darse por terminado.
