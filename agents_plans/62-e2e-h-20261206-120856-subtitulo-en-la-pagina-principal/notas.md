## 2026-12-06 11:10 · Planeando · tareas.md (nuevo)
- Intentado: escribir tareas.md (único plan marcado en el issue) a partir del código de la página de inicio y de los planes de los issues 44, 45 y 46, que pidieron lo mismo con otro texto. La duda de dónde va el nuevo subtítulo respecto a los cuatro que ya hay la resolvió do-factory-decidir (clasificador: clara): después del último y antes del enlace.
- Pasó: tareas.md con una sola tarea (TAREA-01, Tests: unitarios) y progreso.md con ella en [ ]. Se avisa en Contexto de los nueve casos de inicio.spec.ts que caerán al haber cinco <p>.
- Probaría después: Implementando TAREA-01 (una línea en inicio.html); luego Creando tests actualiza inicio.spec.ts.

## 2026-12-06 11:12 · Implementando · TAREA-01 · Quinto subtítulo gris en la página de inicio
- Intentado: añadir `<p>Prueba 20261206-120856</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, después del `<p>Prueba 20261206-102824</p>` y antes del enlace. `inicio.scss` e `inicio.ts` sin cambios (la regla `p` ya da el gris).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (build del cliente correcto). Tests no lanzados: se sabe por el plan que caen los casos de `inicio.spec.ts` que exigen cuatro `<p>`. Wiki sin cambios: el plan no pide documentación y la wiki no describe el contenido del inicio.
- Probaría después: Creando tests, actualizar `inicio.spec.ts` para cinco `<p>`.

## 2026-12-06 11:20 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` para el quinto subtítulo: cinco `<p>` (antes cuatro), elementos `H1,P,P,P,P,P,A`, y casos nuevos de «Prueba 20261206-120856» (texto exacto, justo después de «Prueba 20261206-102824», justo antes del enlace y gris `rgb(128, 128, 128)`). El caso «justo antes del enlace» del issue 46 pasa al nuevo subtítulo. No se leyó el cuerpo de `inicio.html`.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: los .spec.ts no se pueden filtrar) sale con 0; cliente 91 de 91 SUCCESS, servidor sin fallos. Apuntado en progreso.md, sección Tests.
- Probaría después: nada más en esta tarea; Depurando no tiene fallos que arreglar.

## 2026-12-06 11:16 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro tras el commit a0169bf (`inicio.spec.ts`): `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`.
- Pasó: las dos salen con 0. Servidor: 30 tests, 0 fallos, 0 errores. Cliente: 91 de 91 SUCCESS. No se toca código ni tests; wiki sin cambios.
- Probaría después: nada; el issue queda listo para verificar.
