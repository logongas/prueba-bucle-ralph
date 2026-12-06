## 2026-12-06 13:12 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan marcado del issue, siguiendo el del issue 78 (mismo pedido con otro texto).
- Pasó: una tarea, TAREA-01, que añade `<p>Prueba I 20261206-141051</p>` después de «Prueba 20261206-135557» y antes del enlace en `inicio.html`. La duda de dónde ponerlo la resolvió `do-factory-decidir` (clasificador: clara). Creado `progreso.md` con TAREA-01 en `[ ]`. Diecisiete casos de `inicio.spec.ts` que exigen ocho `<p>` caerán al implementarlo: es lo esperado y los actualizará Creando tests o Depurando.
- Probaría después: Implementando TAREA-01.

## 2026-12-06 13:15 · Implementando · TAREA-01 · Noveno subtítulo gris en la página de inicio
- Intentado: añadir `<p>Prueba I 20261206-141051</p>` en `cliente/src/app/shared/common/inicio/inicio.html`, después de «Prueba 20261206-135557» y antes del enlace. Sin cambios en `inicio.scss` ni en `inicio.ts`: la regla `p` ya da el gris.
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh compilar` sale con 0 (servidor y cliente). Tests no lanzados: los casos de `inicio.spec.ts` que exigen ocho `<p>` caerán, como avisa el plan. La wiki no cambia (el plan no pide ninguna página ni tiene candidatas a ADR).
- Probaría después: Creando tests para TAREA-01 (actualizar `inicio.spec.ts` a nueve `<p>`).

## 2026-12-06 13:20 · Creando tests · inicio.spec.ts · TAREA-01
- Intentado: actualizar `cliente/src/app/shared/common/inicio/inicio.spec.ts` a nueve `<p>`: elementos `H1`, nueve `P` y `A`; lista de los nueve textos; los `parrafos.length` a 9; el caso «va justo antes del enlace» pasa de «Prueba 20261206-135557» a «Prueba I 20261206-141051»; casos nuevos del issue 79 (texto exacto, justo después de «Prueba 20261206-135557», justo antes del enlace, gris `rgb(128, 128, 128)`).
- Pasó: `sh .claude/skills/do-proyecto/proyecto.sh test` (sin filtro: el filtro solo vale para el servidor) sale con 0; cliente 103 de 103 SUCCESS, servidor en verde.
- Probaría después: Depurando no debería tener nada que hacer; TAREA-01 tiene sus tests.

## 2026-12-06 13:19 · Depurando · nada que hacer
- Intentado: ejecutar todo sin filtro después de 2e21b05: `sh .claude/skills/do-proyecto/proyecto.sh compilar` y `sh .claude/skills/do-proyecto/proyecto.sh test`.
- Pasó: los dos salen con 0. Servidor: Tests run: 30, Failures: 0, Errors: 0; cliente: TOTAL 103 SUCCESS. No se toca nada.
- Probaría después: nada; la fase Depurando queda terminada.

## 2026-12-06 13:25 · Depurando · compilación del servidor (E2eRoto20261206-141051.java)
- Intentado: `sh .claude/skills/do-proyecto/proyecto.sh compilar` falla con «reached end of file while parsing» en `servidor/src/main/java/E2eRoto20261206-141051.java:[1,16]`. El fichero lo añadió el commit b18fe82, de la persona (sin prefijo de fase), y solo tenía `class E2eRoto {`, sin la llave de cierre. Ningún plan lo pide y nadie usa la clase. Causa, con `do-factory-decidir` en modo causa (clasificador: clara): el culpable es el código. Arreglo: `class E2eRoto20261206_141051 {}`, igual que en el issue 63.
- Descartado: añadir solo la llave (`class E2eRoto {}`), porque daría «duplicate class» con `E2eRoto20261206-095320.java`. Borrar el fichero, porque quita más de lo necesario de algo que añadió la persona.
- Pasó: después del arreglo, `compilar` sale con 0 y `test` sin filtro también sale con 0. Servidor: Tests run: 30, Failures: 0, Errors: 0. Cliente: TOTAL 103 SUCCESS. La wiki no cambia porque no habla de estos ficheros.
- Probaría después: nada en Depurando. La persona decide si se quedan los ficheros `E2eRoto*.java`.
