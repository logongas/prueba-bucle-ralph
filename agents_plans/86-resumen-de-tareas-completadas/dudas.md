# Dudas

## D-01 · ¿Qué texto exacto muestra la página con el número de tareas completadas, y dónde?
- Estado: [x]
- Contexto: el issue 86 pide que la página de la lista muestre cuántas tareas hay completadas (con `GET /tareas/resumen`) y dice que el texto exacto lo decide la persona. Surge en Planeando, al escribir spec.md (ESC-04). La página ya muestra, cuando hay tareas, «N/M tareas» encima de la lista y «N pendientes» debajo.
- Opciones:
  - [ ] «N completadas», debajo de la lista, junto a «N pendientes» (recomendada)
  - [ ] «Completadas: N», debajo de la lista, junto a «N pendientes»
  - [ ] «N de M completadas», debajo de la lista, junto a «N pendientes»
  - [x] Otra: la escribo en un comentario `D-01: ...`
- Respuesta recomendada: «N completadas» debajo de la lista, porque sigue el estilo de «N pendientes», que ya está ahí, y deja los dos recuentos juntos. Sin singular, como «N pendientes» («1 completadas»).
- Descartado: nada.
- Abierto: el issue dice que el texto lo decide la persona.
- Respuesta: «Llevas N completadas» (con N el número de completadas), debajo de la lista, junto a «N pendientes» (desde GitHub, logongas).
