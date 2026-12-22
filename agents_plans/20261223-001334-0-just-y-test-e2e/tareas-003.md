---
description: Playwright preparado con vídeo y el guion de ESC-01 escrito con la app depurada.
---

# Fase 3 · Preparar Playwright y depurar el escenario

Deja la suite e2e funcionando con el seed y el guion de ESC-01. Cargar antes `k-test-e2e` y `k-just`.

- [✅] Preparar el proyecto para tests e2e, en `cliente/e2e/`, según `references/preparar.md` de `k-test-e2e`: `npm install --save-dev @playwright/test@latest` y `npx playwright install chromium` en `cliente/`; `cliente/playwright.config.ts` y `cliente/e2e/seed.spec.ts` como en [`tareas/ficheros.md`](tareas/ficheros.md); `cliente/e2e/fixtures.ts` como en `preparar.md`; y en el `.gitignore` de la raíz `test-results/`, `playwright-report/`, `blob-report/` y `.playwright-cli/`. `test-online-slow` ya está implementada. Hecho cuando, con la app arrancada, `just test-online-slow` pasa y deja el vídeo del seed en `.run/videos/`.
- [✅] Depurar ESC-01 de `/agents_plans/20261223-001334-0-just-y-test-e2e/tareas/escenarios.md` → `cliente/e2e/tareas/test-001-anadir-tarea.guion.md`, con el skill `do-test-e2e-depurar`.
- [✅] Comprobar: `just build`, `just test-offline-fast` y, levantando la app con `just start` si hace falta, `just test-online-slow` acaban con 0.
- [✅] Actualizar la wiki con lo de la fase 3 de «Documentación» de [`tareas.md`](tareas.md).
