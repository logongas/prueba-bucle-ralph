---
description: Publica en GitHub Pages una portada con el enlace al informe de Playwright y a cada vídeo de la última ejecución.
---

# Fase 6 · GitHub Pages

Al acabar, los vídeos y el informe de la última ejecución se ven desde cualquier navegador, sin entrar en GitHub.

- [✅] Activar GitHub Pages con origen en Actions: `gh api -X POST repos/logongas/prueba-bucle-ralph/pages -f build_type=workflow`. Comprobar que el environment `github-pages` permite desplegar desde `master`. Hecho cuando `gh api repos/logongas/prueba-bucle-ralph/pages` da `build_type: workflow`.
- [✅] Crear `.github/claude/portada.sh`, que recibe la carpeta del artefacto `e2e` y crea la del sitio: `informe/` (el `playwright-report` tal cual), `videos/` y un `index.html`. La portada dice la rama, el commit, la fecha y si los e2e han pasado, y tiene un enlace a la ejecución, otro a `informe/index.html` y, por cada vídeo, su nombre, un `<video controls>` y un enlace. Se ve bien en un móvil y no carga nada de fuera. Todo texto se escapa para HTML y las rutas son relativas, porque Pages publica en `/prueba-bucle-ralph/`. Hecho cuando, con los ficheros locales de `.run/videos` y `cliente/playwright-report`, el sitio servido desde una subcarpeta se abre y se reproducen los vídeos en la portada y en el informe.
- [✅] Añadir a `claude-ejecutar.yml` el job `pages`, después de `comprobar` y antes de `gasto`, con el environment `github-pages`. Se ejecuta si hay informe, aunque los e2e hayan fallado; si no lo hay, no se publica y queda lo anterior. Usa `actions/upload-pages-artifact` y `actions/deploy-pages`, con un grupo de `concurrency` propio para que no se pisen dos publicaciones de ramas distintas. El comentario del issue añade la dirección, avisando de que enseña siempre la última ejecución.
- [✅] Comprobar que todo funciona, en GitHub y con la rama `prueba-claude`: un issue completo, de principio a fin. La página `https://logongas.github.io/prueba-bucle-ralph/` se abre sin sesión de GitHub, su informe funciona y los vídeos se reproducen (comprobarlo con un navegador, no solo con `curl`). Una segunda ejecución sustituye a la primera. El comentario lleva todos los enlaces. Al acabar, borrar la rama y cerrar los issues de prueba.
- [✅] Actualizar la wiki: la dirección, que es pública y que solo tiene la última ejecución. Repasar que `claude-en-github.md` describe bien el conjunto.
