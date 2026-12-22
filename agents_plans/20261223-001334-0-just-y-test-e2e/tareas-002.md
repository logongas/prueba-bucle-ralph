---
description: La fábrica, su configuración y los restos de sus pruebas salen del repositorio.
---

# Fase 2 · Quitar la fábrica

Deja `just` como única forma de compilar y probar. Todo lo borrado sigue en el historial de git.

- [✅] Borrar con `git rm -r` `factory/`, los diez `.claude/skills/do-factory-*`, `.claude/skills/do-software-factory-build` y `.github/ISSUE_TEMPLATE/fabrica.yml`. Solo los del repositorio: nada de `~/.claude`.
- [✅] Quitar de `agents.config.js` la entrada `factory` con sus comentarios (quedan `repositorio`, `wiki` y `planes`), y del `.gitignore` la línea `.factory/` con su comentario. Hecho cuando `node --input-type=module -e 'console.log((await import("./agents.config.js")).default)'` enseña solo esas tres entradas.
- [✅] Borrar los restos de las pruebas: los 19 `.txt` de `e2e/` (la carpeta de la raíz) y los tres `servidor/src/main/java/E2eRoto*.java`. Si aparece algo distinto de eso, no borrarlo y decirlo.
- [✅] Corregir el `README.md`: quitar la fábrica y el bucle de Ralph, decir que se compila, arranca y prueba con `just` (detalle en la wiki) y quitar que el cliente no tiene tests unitarios, porque los tiene. El título no cambia.
- [✅] Comprobar: `just build` y `just test-offline-fast` acaban con 0.
- [✅] Actualizar la wiki con lo de la fase 2 de «Documentación» de [`tareas.md`](tareas.md). Hecho cuando `git grep -il 'fábrica\|do-factory\|factory/' -- . ':!agents_plans' ':!metricas'` no da ningún fichero.
