---
name: do-factory-cerrar
description: Cierra un issue de la fábrica después de que la persona lo haya revisado. Enseña lo que se va a fusionar, pide confirmación y lanza factory/cerrar.sh, que pasa la red de seguridad en un clon limpio, hace git merge --squash en la rama de desarrollo, cierra el issue y borra su rama. Lo lanza la persona en el host.
argument-hint: "<número del issue>"
disable-model-invocation: true
---

# /do-factory-cerrar <N>

Cuando `do-factory-siguiente-fase` da un issue por terminado, el bucle trae la rama de desarrollo, pasa todas las pruebas y, si pasan, lo deja en **Humano** para que la persona lo revise. La persona revisa en el **worktree del issue**, `../<repositorio>-wt-issue-N`, cambia lo que quiera (a mano o con la IA, con commits en `issue-N`) y, cuando está conforme, lanza este skill **desde la carpeta principal**, que está siempre en la rama de desarrollo.

Lo irreversible lo hace siempre el script `factory/cerrar.sh`, igual cada vez. Este skill prepara, enseña y pide confirmación.

## 1. Comprobar

- El issue `N` está abierto y su tarjeta está en Humano (`factory/tablero.sh --columna N`). Si no, decirlo y preguntar si se sigue.
- Se está en la carpeta principal y en la rama de desarrollo. Si se está en el worktree del issue, decir que hay que lanzarlo desde la carpeta principal.
- Ni la carpeta principal ni el worktree del issue tienen cambios sin commit (`git status --short` en los dos). Si los tienen, decirlo: hay que hacer commit en `issue-N` o descartarlos. No se hace nada por la persona sin preguntar.
- Si la rama local `issue-N` tiene commits que no están en `origin/issue-N`, se subirán (lo hace el script).

## 2. Enseñar qué se va a fusionar

Desde la rama de desarrollo (`factory.rama` de `agents.config.js`):

- Los commits que entran: `git log --oneline origin/<rama>..origin/issue-N` (y los locales sin subir, si los hay), separando los de la fábrica (`[Fase] ...`) de los de la persona.
- El resumen del cambio: `git diff --stat origin/<rama>...issue-N`.
- El mensaje del commit de la fusión: `feat(#N): <título exacto del issue>`.
- Las órdenes de la red de seguridad (`factory.verificar`: todas las pruebas, incluidos los e2e cuando los haya). Se lanzan en un sandbox nuevo sobre la rama de desarrollo **con el squash ya hecho y antes del push**.

## 3. Confirmar

Preguntar con `AskUserQuestion`, diciendo que fusionar y cerrar no se deshace fácilmente:

- «Cerrar el issue (Recomendado)»: lanzar `factory/cerrar.sh N`.
- «Solo la red de seguridad»: lanzar `factory/cerrar.sh N --verificar`, que no fusiona ni cierra.
- «No, devolverlo a la fábrica»: ver el punto 5.

## 4. Lanzar el script

`factory/cerrar.sh N` (o con `--verificar`). Tarda varios minutos: descarga las dependencias en un sandbox nuevo. Lanzarlo en segundo plano si hace falta y esperar a que termine.

- **Si termina bien**: decir el commit de la fusión y que el issue está cerrado y en Hecho.
- **Si falla**: no se ha subido ni cerrado nada (el script para antes y deja la rama de desarrollo como en el remoto). Enseñar el motivo y:
  - Si es un **conflicto** al traer la rama de desarrollo: lanzar `/do-factory-conflictos N` y, cuando esté resuelto, volver a lanzar este skill.
  - Si es la **red de seguridad**: enseñar las líneas que importan de `.factory/issue-N/verificar.log` y proponer arreglarlo en el worktree con commit en `issue-N` y volver a lanzar, o devolverlo a la fábrica.

## 5. Devolverlo a la fábrica

Si la persona prefiere que la fábrica siga trabajando:

1. En el worktree del issue, apuntar lo que falta en la carpeta del issue: un cambio `[ ]` en `cambios-plan.md` (si es de un plan, con `· Aprobado por la persona` si toca `prd.md`) o una nota en `notas.md` (si es de código). Formatos en `factory/formatos.md`.
2. Commit `[Humano] Revisión: <resumen>` y `git push origin issue-N`.
3. `factory/tablero.sh --mover N Pendiente`. El worktree se queda: lo usa también el bucle.
4. Comentar en el issue, con la marca `<!-- factory -->`, qué se ha pedido. `do-factory-siguiente-fase` lo leerá en la vuelta siguiente.
