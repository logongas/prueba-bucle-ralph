---
name: do-factory-conflictos
model: opus
description: Ayuda a la persona a traer la rama de desarrollo a la rama de un issue cuando hay conflictos que la fábrica no ha sabido resolver, en el worktree del issue. Si la persona ya lo ha resuelto a mano, lo comprueba. Al acabar, sube la rama y devuelve el issue a la fábrica (o deja seguir con /do-factory-cerrar). Lo lanza la persona en el host. Con --respuestas (lo lanza el bucle cuando la persona mueve la tarjeta a Respondido) solo contesta que un conflicto se resuelve con Claude.
argument-hint: "<número del issue> | --respuestas <fichero>"
disable-model-invocation: true
---

# /do-factory-conflictos <N> | --respuestas <fichero>

Un issue llega aquí cuando traer la rama de desarrollo (`factory.rama`) a su rama `issue-N` da conflictos:

- **en el bucle**: `do-factory-fusionar` no ha sabido resolverlos, ha cancelado el merge y el issue está en Humano;
- **al cerrar**: `factory/cerrar.sh` ha parado en el paso 1.

Los comentarios de Humano de un conflicto llevan marca de ronda de tipo `conflictos` (`factory/formatos.md`, «Los comentarios de Humano»), pero no tienen casillas: un conflicto **no se resuelve desde GitHub**. Si la persona mueve la tarjeta a Respondido, el bucle lanza este skill con `--respuestas` (ver «Modo respuestas», al final).

Aquí sí hay alguien delante. Se trabaja en el **worktree del issue**, `../<repositorio>-wt-issue-N` (al lado de la carpeta principal): la carpeta principal no sale nunca de la rama de desarrollo. Los formatos están en `factory/formatos.md`.

Todo lo del issue en GitHub (leer, comentar, su estado, abrir una ronda) se hace con `factory/lib/issue_manager.sh`, con las órdenes sueltas y tal cual: los comentarios se escriben en un fichero de `.factory/issue-N/` del worktree (está en `.gitignore`) y se publican con `factory/lib/issue_manager.sh comentar N --fichero <fichero>`, que les pone la marca de la fábrica. Donde un texto lleva `@<persona>`, la cuenta sale de `factory/lib/issue_manager.sh persona`.

## 1. Preparar

- Crear el worktree si no existe: `git worktree add ../<repositorio>-wt-issue-N issue-N` (desde la carpeta principal, después de `git fetch --prune origin`). Si existe, trabajar en él.
- El issue tiene que estar en **Humano** (`factory/lib/issue_manager.sh estado N`) y sin un agente trabajando (`factory/lib/issue_manager.sh trabajando N --ver` sale con 1). **Si no, decirlo y no seguir**: el issue está en el bucle.
- El worktree no tiene que tener cambios sin commit. Si los tiene, decirlo y preguntar qué hacer con ellos.
- Traer lo último: `git merge --ff-only origin/issue-N` en el worktree.
- Leer el issue (`factory/lib/issue_manager.sh leer N`), sus planes, `notas.md` (ahí `do-factory-fusionar` dejó qué chocaba y por qué no lo resolvió) y los comentarios de la fábrica (`factory/lib/issue_manager.sh comentarios N`).

## 2. ¿Ya está resuelto?

Si la persona dice que ya ha hecho el merge, o si ya lo está (`git merge-base --is-ancestor origin/<rama> issue-N` sale con 0), **comprobarlo** en vez de repetirlo:

- `origin/<rama>` está dentro de `issue-N` (la orden de arriba).
- No hay un merge a medias (`git rev-parse -q --verify MERGE_HEAD` no da nada).
- No queda ninguna marca de conflicto: `git grep -n -E '^(<<<<<<<|=======|>>>>>>>)'` no da nada.
- Compila, con las órdenes de la página de desarrollo de la wiki.

Si algo falla, decir qué y seguir con el punto 3. Si todo está bien, saltar al 4.

## 3. Resolver con la persona

1. `git merge origin/<rama>` en el worktree.
2. Por cada fichero en conflicto (`git diff --name-only --diff-filter=U`): enseñar los dos lados y qué quería cada uno (nuestro issue y el `feat(#M)` que trae la rama de desarrollo, leyendo el issue M con `factory/lib/issue_manager.sh leer M`), proponer cómo queda y preguntar con `AskUserQuestion`, con la propuesta como primera opción «(Recomendado)». La persona también puede editarlo ella.
3. Cuando no quede ninguno: comprobar que no quedan marcas y que compila, `git add` y `git merge --continue` (o `git commit`) con el mensaje `[Humano] trae <rama>: conflictos en <ficheros>`.

## 4. Devolverlo

1. `git push origin issue-N`.
2. Comentar en el issue (`factory/lib/issue_manager.sh comentar N --fichero <fichero>`) qué chocaba y cómo se ha resuelto, con el SHA del commit sin comillas invertidas.
3. Según de dónde venía:
   - **Del bucle**: `factory/lib/issue_manager.sh mover N Pendiente`. La vuelta siguiente lo verá: el merge trae código que nadie ha probado en esta rama, así que irá a Depurando.
   - **Del cierre**: decir que ya se puede volver a lanzar `/do-factory-cerrar N`.

## Modo respuestas

`/do-factory-conflictos --respuestas <fichero>`, en el worktree del issue, sin nadie delante: **no se pregunta nada ni se toca la rama**.

**Permisos**: esta sesión corre con una lista cerrada (`aplicar_respuestas` en `factory/factory.sh`) y lo que no está en ella se deniega. Leer con Read, Grep y Glob; crear y cambiar ficheros con Edit y Write, nunca con `sed`, `cat >` ni redirecciones; en Bash, **una sola orden por llamada**, tal cual la da este skill (`git ...`, `factory/lib/issue_manager.sh ...`, `factory/cerrar.sh ...`): sin `;`, `&&`, `|`, `cd`, bucles ni `$(...)`, y el mensaje del commit con `-m`.

1. Leer la cabecera del fichero (`tipo`, `issue`, `url` del comentario de la ronda). Si el tipo no es `conflictos`, no tocar nada y terminar sin la línea `HUMANO:` (el bucle se para).
2. Comentar en el issue con `comentar` (no con `abrir-ronda`: la ronda sigue siendo la misma). El cuerpo, en un fichero de `.factory/issue-N/` del worktree, y `factory/lib/issue_manager.sh comentar N --fichero <fichero>`:
   ~~~markdown
   ### Conflicto: se resuelve con Claude
   @<persona>, un conflicto no se puede resolver desde GitHub: hace falta alguien delante. En el worktree del issue:

   ```
   cd <worktree>
   claude      # y dentro: /do-factory-conflictos N
   ```
   ~~~
3. Pasar el issue a Humano (`factory/lib/issue_manager.sh mover N Humano`) y terminar con la última línea `HUMANO: Humano`.
