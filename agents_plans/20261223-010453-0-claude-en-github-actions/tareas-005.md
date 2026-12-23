---
description: Se pasan los tests e2e con just test-online-slow y sus vídeos y el informe de Playwright quedan como artefacto de la ejecución.
---

# Fase 5 · Tests e2e

Al acabar, cada ejecución pasa los e2e y se pueden descargar sus vídeos y su informe, también cuando fallan.

- [✅] Añadir al job `comprobar`, con la app ya arrancada y antes de `just stop`, el paso `just test-online-slow`. Solo se ejecuta si la app ha arrancado, aunque hayan fallado los tests anteriores. Si falla, el job sale en rojo. Su resultado se añade al resumen y a las salidas del job, y con ellas al comentario del issue.
- [✅] Subir, también si los e2e han fallado, un artefacto `e2e` (30 días, con `include-hidden-files: true`) con `.run/videos/` y `cliente/playwright-report/`. El job da como salida si hay informe. Añadir al comentario del issue el enlace al artefacto (salida `artifact-url` de `actions/upload-artifact`), avisando de que para descargarlo hay que haber entrado en GitHub.
- [✅] Comprobar que todo funciona, en GitHub y con la rama `prueba-claude`. (1) Con los e2e bien: se descarga con `gh run download` y hay un `.webm` por test y el `index.html` del informe. (2) Con un e2e roto a propósito en la rama: ejecución en rojo y el artefacto está igualmente. Al acabar, borrar la rama y cerrar los issues de prueba.
- [✅] Actualizar la wiki: los e2e y su artefacto en `claude-en-github.md`, y el enlace desde la sección «Tests e2e» de `desarrollo.md`.
