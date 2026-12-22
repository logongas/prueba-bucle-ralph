---
description: El test e2e de añadir una tarea, ejecutado en verde y con su vídeo.
---

# Fase 4 · Crear y ejecutar el test

Deja el test de ESC-01 en verde y su vídeo listo para verlo.

- [✅] Crear `cliente/e2e/tareas/test-001-anadir-tarea.spec.ts`, con el skill `do-test-e2e-crear` y el guion `cliente/e2e/tareas/test-001-anadir-tarea.guion.md`.
- [✅] Suite y vídeo: levantar la app con `just start` si hace falta y lanzar `just test-online-slow`. Hecho cuando acaba con 0 y en `.run/videos/` hay un `.webm` del test 001 que dura más de 3 segundos (`ffprobe`) y en el que se ve la tarea en la lista (sacar un fotograma con `ffmpeg` y mirarlo). Al acabar, `just stop` y decir la ruta del vídeo.
- [✅] Actualizar la wiki: revisar que lo escrito en la fase 3 sigue siendo cierto, y corregirlo si no.
