## 2026-12-06 12:30 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan que pide el issue, a partir del issue y del código de `cliente/src/app/shared/common/inicio/`, siguiendo el plan del issue 62.
- Pasó: una tarea, TAREA-01: añadir `<p>Red 20261206-122813</p>` tras el `<p>` del issue 62 y antes del enlace. La duda de dónde ponerlo la resolvió `do-factory-decidir` (clasificador: clara, opción a, como en los issues 44, 45, 46 y 62). Se crea `progreso.md` con TAREA-01 en `[ ]`.
- Probaría después: Implementando hace TAREA-01. Once casos de `inicio.spec.ts` que exigen cinco `<p>` caerán y los actualizará Creando tests o Depurando.

## 2026-12-06 12:32 · Implementando · TAREA-01 · Sexto subtítulo gris en la página de inicio
- Intentado: añadir `<p>Red 20261206-122813</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, tras el `<p>Prueba 20261206-120856</p>` y antes del enlace. `inicio.scss` e `inicio.ts` sin cambios: la regla `p { color: gray; }` lo pone gris.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (ng build correcto). Tests no lanzados. Wiki sin cambios: el plan no pide documentación y la wiki no describe el contenido del inicio.
- Probaría después: Creando tests actualiza `inicio.spec.ts` (los once casos que exigen cinco `<p>` caerán, como dice el plan).

## 2026-12-06 12:40 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` para TAREA-01 sin leer `inicio.html`: los casos de cinco `<p>` pasan a seis, los elementos a `H1, P×6, A`, el caso «justo antes del enlace» pasa del subtítulo del issue 62 al nuevo, y cuatro casos nuevos del issue 63 («Red 20261206-122813»: texto exacto, justo después de «Prueba 20261206-120856», justo antes del enlace, gris `rgb(128, 128, 128)`).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: un `.spec.ts` no vale como filtro) sale con 0: servidor 30 tests, BUILD SUCCESS; cliente 94 de 94 SUCCESS.
- Probaría después: Depurando no tiene nada que arreglar; el issue puede pasar a verificar.

## 2026-12-06 12:36 · Depurando · nada que hacer
- Intentado: compilar y pasar todos los tests sin filtro tras el commit 8da4b7c: `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`.
- Pasó: las dos salen con 0. Compilar: ng build «Application bundle generation complete». Test: servidor 30 tests, Failures 0, Errors 0, BUILD SUCCESS; cliente 94 de 94 SUCCESS. No se toca código ni tests.
- Probaría después: nada en Depurando; el issue puede pasar a verificar.

## 2026-12-06 12:43 · Depurando · compilación del servidor (E2eRoto20261206-122813.java)
- Intentado: `sh .claude/skills/do-proyecto/proyecto.sh compilar` falla con «reached end of file while parsing» en `servidor/src/main/java/E2eRoto20261206-122813.java:[1,16]`. El fichero lo añadió el commit humano a250432 (sin prefijo de fase) y solo tenía `class E2eRoto {`, sin la llave de cierre. Ningún plan lo pide y nadie usa `E2eRoto`. La causa, con `do-factory-decidir` en modo causa (clasificador: clara): el culpable es el código, no un test ni un plan. Arreglo: `class E2eRoto20261206_122813 {}`. Es una clase no pública, así que su nombre no tiene que coincidir con el del fichero.
- Descartado: añadir solo la llave (`class E2eRoto {}`), como en el issue 45. Ahora daría «duplicate class», porque `E2eRoto20261206-095320.java` ya declara `class E2eRoto {}` en el mismo paquete por defecto. También descartado borrar el fichero, que quita lo que añadió la persona más de lo necesario.
- Pasó: tras el arreglo, `compilar` sale con 0 y `test` sin filtro sale con 0: servidor BUILD SUCCESS; cliente 94 de 94 SUCCESS. Wiki sin cambios: no habla de estos ficheros.
- Probaría después: nada en Depurando. La persona decide si los ficheros `E2eRoto*.java` deben quedarse.
