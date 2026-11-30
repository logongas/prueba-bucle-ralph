## 2026-11-30 · Planeando · tareas.md
- Intentado: escribir tareas.md (único plan del issue) y progreso.md; la duda de qué hacer con el contador «N/M tareas» de #10 se resolvió con do-factory-decidir (obvia por el issue: se conserva).
- Pasó: tareas.md con una tarea; sin dudas abiertas.
- Probaría después: nada; seguir con Implementando.

## 2026-11-30 · Implementando · TAREA-01
- Intentado: añadir `<p>{{ tareasPendientes }} pendientes</p>` tras el `</ul>` dentro del `@else` de `app.component.html`; compilar con `npm run build` (tras `npm ci`).
- Pasó: compila sin errores. Wiki: no hay nada que actualizar (la wiki no documenta el cliente).
- Probaría después: nada; seguir con Creando tests.

## 2026-11-30 · Creando tests · app.component.spec.ts · TAREA-01
- Intentado: añadir al final de `cliente/src/app/app.component.spec.ts` un `describe` para el issue 16 con 4 tests de plantilla renderizada: «2 pendientes» con 2 pendientes y 1 completada; el `<p>` es el `nextElementSibling` del `<ul>`; al hacer `click()` en un checkbox y responder 200 la única petición no GET, pasa a «1 pendientes»; sin tareas no hay «pendientes». Sin leer los cuerpos del componente: la petición del cambio se responde por método (`!== 'GET'`), no por ruta.
- Pasó: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless --include src/app/app.component.spec.ts` → 39 de 39 pasan (4 nuevos). Apuntada la clase en `progreso.md`, sección «Tests».
- Probaría después: nada; TAREA-01 tiene sus tests unitarios y pasan. Seguir con Depurando (o cerrar, si no hay nada en rojo).

## 2026-11-30 · Depurando · nada que hacer
- Intentado: compilar y pasar todo después de 8532bc9: `cd servidor && ./mvnw -q verify` y `cd cliente && npm run build && npx ng test --no-watch --browsers=ChromeHeadless`.
- Pasó: servidor, rc 0 y 22 tests en 8 clases, 0 fallos (recuento de `target/surefire-reports`, porque `-q` no imprime el resumen). Cliente: bundle generado sin errores y Karma «Executed 39 of 39 SUCCESS»: los 39 `it(` del spec, que incluyen los 4 nuevos del describe «Issue 16 · TAREA-01» y los de #10 («TAREA-02 · tareasPendientes y contador»). No se ha tocado código ni tests.
- Probaría después: nada; el issue está listo para la verificación y el cierre.
