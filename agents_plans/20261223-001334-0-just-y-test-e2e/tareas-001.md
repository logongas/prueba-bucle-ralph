---
description: El proyecto se compila, arranca, para y prueba con las recetas estándar de just.
---

# Fase 1 · Recetas estándar de just

Deja la app manejable solo con `just`. Antes de cada tarea, cargar el skill `k-just`.

- [✅] Crear el `justfile` desde la plantilla: copiar a la raíz con `cp -a` el contenido de `~/.claude/skills/k-just/plantilla/` (`justfile`, `justfile.extension` y `scripts/`), quitar del `justfile` la línea de `db_port` y poner en `scripts/` el contenido de [`tareas/ficheros.md`](tareas/ficheros.md) (`lib/comun.sh`, `help`, `info`, `build`, `start`, `stop`, `test-offline-fast` y `test-online-slow`). Los otros cuatro scripts de test se quedan como en la plantilla. Hecho cuando `just --list` enseña las diez recetas y `shellcheck -x scripts/*.sh` no da avisos.
- [✅] Añadir `.run/` y `.env` al `.gitignore` de la raíz.
- [✅] Comprobar: `just build`, `just test-offline-fast`, `just start`, `just info` (los dos servicios con `running` verdadero), `just stop` y `just info` (los dos con `running` falso) acaban con 0. `just test-offline-slow` falla con «no está implementado». Si 8080 o 4200 están ocupados por otro programa, no pararlo: acabar mal y decir cuál es.
- [✅] Actualizar la wiki con lo de la fase 1 de «Documentación» de [`tareas.md`](tareas.md), leyendo antes `agents_wiki/wiki-update.md`.
