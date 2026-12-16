## 2026-12-15 14:40 · Planeando · tareas.md (nuevo)
- Intentado: escribir tareas.md, el único plan marcado. Se leyeron tarea-listado.html y tarea-listado.scss (la cabecera azul del issue 90 y el `<h1>` de la página) y los planes de los issues 90 y 23. La duda de qué es «el título de la tabla» y qué se pone en rojo pasó a do-factory-decidir. El clasificador dio NO CLARA. Hubo un razonador y un refutador por lectura, y los dos refutadores tumbaron su opción por R1 (qué elemento llama el issue «título de la tabla»).
- Pasó: A HUMANO → D-01 en dudas.md. tareas.md no se ha escrito.
- Probaría después: con D-01 respondida, escribir tareas.md con una sola TAREA-01, un cambio en tarea-listado.scss: el fondo de `.tareas-cabecera` a #ff0000, o `h1 { color: #ff0000; }`. Tests: unitarios, con el color calculado `rgb(255, 0, 0)` del elemento elegido, como en el issue 23.

## 2026-12-15 14:50 · Planeando · tareas.md (nuevo)
- Intentado: con D-01 resuelta (la cabecera «Hecha · Tarea · Acciones» con fondo #ff0000 y texto blanco), escribir tareas.md, el único plan marcado. Se releyeron tarea-listado.scss, el plan del issue 90 y los tests de la cabecera (tarea-listado-tabla.spec.ts, que no comprueban colores).
- Pasó: tareas.md escrito con una sola TAREA-01 (cambiar el fondo de .tareas-cabecera a #ff0000 y renombrar $tabla-azul), Tests: unitarios, y la decisión de D-01 en Decisiones. progreso.md creado con TAREA-01 en [ ].
- Probaría después: Implementando, TAREA-01.

## 2026-12-15 14:48 · Implementando · TAREA-01
- Intentado: en tarea-listado.scss, `$tabla-azul: #6178e6` se sustituye por `$tabla-cabecera-fondo: #ff0000`, que usa el `background` de `.tareas-cabecera` (era su único uso). El texto sigue `#fff`, en negrita, y las líneas entre columnas siguen blancas semitransparentes. Nada más cambia.
- Pasó: `sh .claude/skills/do-software-factory-build/proyecto.sh compilar` sale con 0 (ng build correcto). La wiki no se toca: no describe los colores de las páginas, y no hay candidatas a ADR. No se han lanzado tests.
- Probaría después: Creando tests, TAREA-01 (fondo calculado `rgb(255, 0, 0)` y texto `rgb(255, 255, 255)` de `.tareas-cabecera`; el `<h1>` no rojo).

## 2026-12-15 14:55 · Creando tests · TareaListado cabecera-color · TAREA-01
- Intentado: escribir el test unitario de TAREA-01 sin leer el código del componente (solo tareas.md, D-01 y cómo se monta tarea-listado-tabla.spec.ts). Nuevo `tarea-listado-cabecera-color.spec.ts`, 5 casos: fondo calculado de `.tareas-cabecera` `rgb(255, 0, 0)`, no el azul `rgb(97, 120, 230)`, texto blanco en la cabecera y en sus tres `<span>` («Hecha», «Tarea», «Acciones»), y el `<h1>` ni con texto ni con fondo rojo.
- Pasó: los `.spec.ts` no se pueden filtrar, así que se lanzó `proyecto.sh test` sin filtro: sale con 0, el cliente da TOTAL: 144 SUCCESS (con los 5 nuevos) y el servidor también pasa.
- Probaría después: nada en Creando tests; TAREA-01 ya tiene su clase de tests unitarios.

## 2026-12-15 14:53 · Depurando · nada que hacer
- Intentado: después del último commit f80a7eb (tarea-listado-cabecera-color.spec.ts), compilar y pasar todos los tests sin filtro: `sh .claude/skills/do-software-factory-build/proyecto.sh compilar` y `sh .claude/skills/do-software-factory-build/proyecto.sh test`.
- Pasó: las dos salen con 0. Compila el servidor y el cliente (ng build: «Application bundle generation complete»). Servidor: Tests run: 45, Failures: 0, Errors: 0, Skipped: 0, BUILD SUCCESS. Cliente: TOTAL: 144 SUCCESS. No se ha tocado código ni tests.
- Probaría después: nada en Depurando; el issue puede pasar a la fase siguiente.
