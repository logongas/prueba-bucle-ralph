## 2026-12-15 13:16 · Planeando · tareas.md (nuevo)
- Intentado: escribir tareas.md, único plan marcado del issue. Se descargó y miró la imagen (tabla en tarjeta, cabecera azul, filas en cebra, buscador y paginación) y se revisaron la plantilla, el scss y los tests de tarea-listado.
- Pasó: do-factory-decidir (clasificador, CLARA): mantener <ul>/<li> con aspecto de tabla por CSS, cabecera <div> aparte «Hecha · Tarea · Acciones», sin buscador/orden/paginación, solo la lista. Los tests fijan que el <ul> sea único, que su hermano siguiente sea «N pendientes» y que haya un <li> por tarea: por eso ni <table>, ni cabecera <li>, ni envolver el <ul>. Una sola tarea, TAREA-01.
- Probaría después: Implementando TAREA-01; comprobar con `test` que siguen pasando los tests de tarea-listado.

## 2026-12-15 13:20 · Implementando · TAREA-01
- Intentado: en tarea-listado.html, un `<div class="tareas-cabecera">` con «Hecha», «Tarea» y «Acciones» justo antes del `<ul>`, que pasa a tener la clase `tareas-tabla`; nada más del marcado cambia. En tarea-listado.scss, cabecera y filas con el mismo grid de tres columnas (4rem · 1fr · auto), cabecera azul #6178e6 con texto blanco en negrita y esquinas superiores redondeadas, `ul` sin viñetas ni márgenes, fondo blanco, esquinas inferiores redondeadas, ambos con el mismo ancho (100 %, máx. 48rem) y la misma sombra suave; filas en cebra (#f5f6fa) con línea fina #e3e6ef; `.tarea-texto` en negrita y #2b3445; `.completada` sigue tachando.
- Pasó: `proyecto.sh compilar` sale con 0; `proyecto.sh test` sale con 0 (cliente: 130 de 130 SUCCESS). Wiki sin cambios: el plan dice que no describe el aspecto de las páginas y no había candidatas a ADR.
- Probaría después: Creando tests de TAREA-01 (cabecera antes del único `<ul>`, clase `tareas-tabla`, un `<li>` por tarea, sin cabecera cuando no hay tareas).

## 2026-12-15 13:25 · Creando tests · tarea-listado-tabla.spec.ts · TAREA-01
- Intentado: spec unitario del cliente (TestBed + HttpTestingController, como tarea-listado-resumen.spec.ts) con 9 casos: una sola `.tareas-cabecera`, `<div>` justo antes del único `<ul>` y fuera de cualquier `<li>`; tres `<span>` «Hecha», «Tarea», «Acciones» en orden; `<ul class="tareas-tabla">`; un `<li class="tarea">` por tarea (3 con tres tareas, 1 con una) con su checkbox, `.tarea-texto`/`.completada` y «Borrar»; «N pendientes» sigue siendo el hermano siguiente del `<ul>`; sin tareas, ni cabecera ni `<ul>`.
- Pasó: `proyecto.sh test` (sin filtro: el filtro solo vale para el servidor) sale con 0; servidor 45 tests sin fallos; cliente TOTAL: 139 SUCCESS (antes 130: los 9 nuevos pasan).
- Probaría después: Depurando no debería tener nada que arreglar; TAREA-01 ya tiene su clase de tests.

## 2026-12-15 13:24 · Depurando · nada que hacer
- Intentado: `proyecto.sh compilar` y `proyecto.sh test` sin filtro, sobre 7cd021c (después de añadir tarea-listado-tabla.spec.ts).
- Pasó: compilar sale con 0 (ng build: Application bundle generation complete). test sale con 0: servidor Tests run: 45, Failures: 0, Errors: 0 (BUILD SUCCESS); cliente TOTAL: 139 SUCCESS. No se toca nada.
- Probaría después: nada de Depurando; el issue puede pasar a la siguiente fase.
