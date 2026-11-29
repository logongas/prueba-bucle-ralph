---
name: do-factory-dudas
description: Fase Humano de la fábrica. Plantea a la persona, una a una, las dudas sin resolver de dudas.md de un issue, apunta sus respuestas, hace su commit en la rama del issue y devuelve el issue al bucle (columna Pendiente). Lo lanza la persona en el host, no el bucle.
argument-hint: "<carpeta-del-issue>"
disable-model-invocation: true
---

# /do-factory-dudas <carpeta>

El bucle pasa un issue a **Humano** cuando hace falta una respuesta que solo puede dar una persona, y lo comenta en el issue con la orden para lanzar este skill. Aquí sí hay alguien delante: es el único skill de la fábrica que pregunta.

Los formatos están en `factory/formatos.md`. `N` es el número del issue, sacado del nombre de la carpeta.

## 1. Preparar

- Se trabaja en el **worktree del issue**, `../<repositorio>-wt-issue-N`, al lado de la carpeta principal, que no sale nunca de la rama de desarrollo. Si no se está en él, decirlo y proponer abrir Claude allí (`cd ../<repositorio>-wt-issue-N`); si no existe, crearlo desde la carpeta principal con `git worktree add ../<repositorio>-wt-issue-N issue-N`. Antes, `git merge --ff-only origin/issue-N`.
- Comprobar que el bucle no está en este issue: el issue no tiene la etiqueta `agente trabajando` y su columna es Humano (`factory/tablero.sh --columna N`). Si no, decirlo y preguntar si se sigue.
- Leer el cuerpo del issue, los comentarios de la fábrica, los planes, `notas.md`, `cambios-plan.md` y `dudas.md`.

## 2. Las dudas, una a una

Por cada duda con `Estado: [ ]`, en orden:

1. Contar en dos o tres líneas el contexto, lo descartado y por qué no se pudo decidir.
2. Preguntar con `AskUserQuestion`, con la **respuesta recomendada** como primera opción, marcada «(Recomendado)», y las alternativas razonables. Si la respuesta es abierta, preguntar en texto diciendo qué respondería yo y por qué.
3. Si la respuesta abre dudas nuevas, preguntarlas también.
4. Apuntar en `dudas.md` la respuesta en `Respuesta:` y poner `Estado: [x]`.
5. Si la respuesta cambia un plan, apuntarlo en `cambios-plan.md` como un cambio `[ ]`, con `· Prueba: D-nn` y, si es `prd.md`, con `· Aprobado por la persona (D-nn)`. Los planes no se cambian aquí: los cambia `do-factory-fase-planeando` en la vuelta siguiente.
6. Si la duda pide un arreglo que no es una respuesta (por ejemplo, un conflicto al traer la rama de desarrollo, o una fusión que falló), ayudar a la persona a hacerlo en esta sesión y apuntar en `Respuesta:` qué se hizo.

No se pregunta lo que se puede comprobar leyendo: eso se mira.

## 3. Devolver el issue al bucle

Cuando no quede ninguna duda `[ ]`:

1. **Un commit propio** en la rama `issue-N`, con lo que se haya tocado (`dudas.md`, `cambios-plan.md`...):
   ```bash
   git commit -m "[Humano] Dudas resueltas: <resumen en una línea>"
   ```
   Es lo que le dice a `do-factory-siguiente-fase` que las respuestas son de la persona. Después, `git push origin issue-N`, para que el commit se vea en GitHub.
2. **Mover la tarjeta a Pendiente**: `factory/tablero.sh --mover N Pendiente`. Así el bucle vuelve a coger el issue.
3. **Comentarlo en el issue**, con la marca:
   ```markdown
   <!-- factory -->
   ### Dudas resueltas
   - D-01 · <pregunta> → <respuesta>
   - ...
   - **Commit**: a1b2c3d [Humano] Dudas resueltas: ...
   ```
   El SHA, sin comillas invertidas, para que GitHub lo enlace.
4. El worktree se queda: el bucle también trabaja en él. Solo tiene que quedar sin cambios sin commit.

Si la persona para a medias, se hace el commit de lo resuelto, pero la tarjeta se queda en Humano y se dice qué dudas quedan.
