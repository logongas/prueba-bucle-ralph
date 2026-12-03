# Dudas

## D-01 · ¿Qué texto lleva el título rojo de la página de inicio?
- Estado: [x]
- Contexto: surge en Planeando, al escribir `tareas.md`. El issue pide «un título» en la página principal, en rojo, pero no dice qué texto lleva. Ni la wiki ni el plan del issue 20 lo dicen: `agents_plans/20-pagina-de-inicio/tareas.md` dejó los títulos del inicio para otro issue. El resto ya está decidido: la página principal es `Inicio` (ruta `/`, `cliente/src/app/shared/common/inicio/`). El título es un `<h1>` que va antes del enlace «Lista de tareas», con `color: red` en un `inicio.scss` nuevo.
- Opciones:
  - [ ] «Inicio», el nombre de la página (recomendada)
  - [ ] «Lista de tareas», el nombre de la aplicación
  - [x] Otra: la escribo en un comentario `D-01: ...`
- Respuesta recomendada: «Inicio». Es distinto del enlace que tiene justo debajo («Lista de tareas») y del `<h1>` de `/tareas`. Con «Lista de tareas», la página mostraría dos veces seguidas el mismo texto. Es una preferencia débil: las dos opciones cumplen lo que pide el issue y cuestan lo mismo de hacer y de deshacer.
- Descartado: nada. Las dos opciones superan la refutación. Los tests de `inicio.spec.ts` que exigen un único elemento caen con cualquier título, y los actualizará la fase Creando tests o Depurando.
- Abierto: el texto es una preferencia de la persona, y nada de lo escrito (issue, wiki, planes) lo decide. Puede que quiera otro texto, por ejemplo uno de bienvenida.
- Respuesta: Otra: el título es «Aplicación educativa de lista de tareas». (desde GitHub, logongas)
