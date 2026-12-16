# Dudas

## D-01 · ¿Qué es «el título de la tabla» que pasa a rojo #ff0000, y qué se pone en rojo?
- Estado: [x]
- Contexto: surge en Planeando, al escribir `tareas.md`, el único plan marcado. El issue dice «el titulo de la tabla de los tareas que sea en rojo #ff0000». En la página `/tareas` (`cliente/src/app/features/tarea/paginas/tarea-listado/`) hay dos candidatos. El primero es la cabecera de columnas de la tabla, `<div class="tareas-cabecera">` con «Hecha · Tarea · Acciones», que desde el issue 90 tiene fondo azul `#6178e6` y texto blanco en negrita. El segundo es el `<h1>` «Mi lista de tareas (Pruebas)», arriba de la página. `do-factory-decidir` (modo diseño) no ha podido elegir. Un refutador tumbó «la cabecera» porque en el repositorio «título» siempre ha sido el `<h1>` (issues 88 y 89) y el plan del 90 llama «cabecera» a la fila de columnas. El otro tumbó «el `<h1>`» porque el issue dice «de la tabla», el `<h1>` es el título de la página y en el plan del 90 queda fuera de la tabla.
- Opciones:
  - [x] La cabecera de la tabla («Hecha · Tarea · Acciones») con el fondo en #ff0000 en vez del azul, y el texto sigue blanco (recomendada)
  - [ ] El título de la página, el `<h1>` «Mi lista de tareas (Pruebas)», con el texto en #ff0000, y la cabecera de la tabla sigue azul
  - [ ] Otra: la escribo en un comentario `D-01: ...`
- Respuesta recomendada: la cabecera con fondo rojo. El issue dice «de la tabla», y lo único que encabeza la tabla es esa fila. El color que domina en ella es el fondo, y el texto en rojo sobre el azul apenas se leería. Es una preferencia débil: las dos opciones son un cambio de una línea en `tarea-listado.scss` y se deshacen igual de fácil.
- Descartado: poner en rojo el texto de la cabecera sobre su fondo azul, porque el rojo sobre `#6178e6` casi no se lee y habría que inventar otro fondo que nadie ha pedido.
- Abierto: el texto del issue vale para las dos lecturas, y nada de lo escrito (issue, planes del 88, 89 y 90, wiki) decide cuál quiere la persona.
- Respuesta: la cabecera de la tabla («Hecha · Tarea · Acciones», `.tareas-cabecera`) con el fondo en #ff0000 en vez del azul `#6178e6`, y el texto sigue blanco (desde GitHub, lgonzalezmislata).
