---
name: do-factory-cerrar
description: Cierra un issue de la fábrica después de que la persona lo haya revisado. Enseña lo que se va a fusionar, pide confirmación y lanza factory/cerrar.sh, que pasa la red de seguridad en un clon limpio, hace git merge --squash en la rama de desarrollo, cierra el issue y borra su rama. Lo lanza la persona en el host.
argument-hint: "<número del issue>"
disable-model-invocation: true
---

# /do-factory-cerrar <N>

Cuando `do-factory-siguiente-fase` da un issue por terminado, el bucle no lo fusiona: lo pasa a **Humano** para que la persona lo revise. La persona revisa la rama `issue-N` en su terminal, cambia lo que quiera (a mano o con la IA, con commits en `issue-N`) y, cuando está conforme, lanza este skill.

Lo irreversible lo hace siempre el script `factory/cerrar.sh`, igual cada vez. Este skill prepara, enseña y pide confirmación.

## 1. Comprobar

- El issue `N` está abierto y su tarjeta está en Humano (`factory/tablero.sh --columna N`). Si no, decirlo y preguntar si se sigue.
- El checkout no tiene cambios sin commit (`git status --short`). Si los tiene, decirlo: hay que hacer commit en `issue-N` o descartarlos. No se hace nada por la persona sin preguntar.
- Si la rama local `issue-N` tiene commits que no están en `origin/issue-N`, se subirán (lo hace el script).

## 2. Enseñar qué se va a fusionar

Desde la rama de desarrollo (`factory.rama` de `agents.config.js`):

- Los commits que entran: `git log --oneline origin/<rama>..origin/issue-N` (y los locales sin subir, si los hay), separando los de la fábrica (`[Fase] ...`) de los de la persona.
- El resumen del cambio: `git diff --stat origin/<rama>...issue-N`.
- El mensaje del commit de la fusión: `feat(#N): <título exacto del issue>`.
- Las órdenes de la red de seguridad (`factory.verificar`), que se lanzarán en un sandbox nuevo clonado de `issue-N`.

## 3. Confirmar

Preguntar con `AskUserQuestion`, diciendo que fusionar y cerrar no se deshace fácilmente:

- «Cerrar el issue (Recomendado)»: lanzar `factory/cerrar.sh N`.
- «Solo la red de seguridad»: lanzar `factory/cerrar.sh N --verificar`, que no fusiona ni cierra.
- «No, devolverlo a la fábrica»: ver el punto 5.

## 4. Lanzar el script

`factory/cerrar.sh N` (o con `--verificar`). Tarda varios minutos: descarga las dependencias en un sandbox nuevo. Lanzarlo en segundo plano si hace falta y esperar a que termine.

- **Si termina bien**: decir el commit de la fusión y que el issue está cerrado y en Hecho.
- **Si falla**: no se ha fusionado ni cerrado nada (el script para antes). Enseñar el motivo y, si es la red de seguridad, las líneas que importan de `.factory/issue-N/verificar.log`. Proponer qué hacer: arreglarlo en esta sesión con commit en `issue-N` y volver a lanzar, o devolverlo a la fábrica.

## 5. Devolverlo a la fábrica

Si la persona prefiere que la fábrica siga trabajando:

1. En `issue-N`, apuntar lo que falta en la carpeta del issue: un cambio `[ ]` en `cambios-plan.md` (si es de un plan, con `· Aprobado por la persona` si toca `prd.md`) o una nota en `notas.md` (si es de código). Formatos en `factory/formatos.md`.
2. Commit `[Humano] Revisión: <resumen>` y `git push origin issue-N`.
3. `factory/tablero.sh --mover N Pendiente`, y volver a la rama de desarrollo.
4. Comentar en el issue, con la marca `<!-- factory -->`, qué se ha pedido. `do-factory-siguiente-fase` lo leerá en la vuelta siguiente.
