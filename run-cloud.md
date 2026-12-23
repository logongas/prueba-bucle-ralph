# Ejecutar Claude en la nube (GitHub Actions)

Se le pide a Claude, desde GitHub, un cambio en una rama. Claude lo programa en una máquina de GitHub, los commits se suben directamente a esa rama (sin pull request), se comprueba el resultado y se dice lo que ha costado.

- [Parte 1: para quien lo usa](#parte-1-para-quien-lo-usa)
- [Parte 2: para un agente que lo modifica](#parte-2-para-un-agente-que-lo-modifica)

# Parte 1: para quien lo usa

## Antes de usarlo

- Necesitas **permiso de escritura** en el repositorio.
- La rama tiene que existir ya en GitHub. No se crea sola.
- El repositorio es público: **no pongas nada secreto en el prompt**.
- Tiene que existir el secreto `CLAUDE_CODE_OAUTH_TOKEN` (ver [El token](#el-token)).

## Lanzarlo desde un issue

1. Crea un issue con el formulario **Claude** y rellena `Rama` y `Prompt`. Con esto todavía no pasa nada.
2. Ponle la etiqueta **`claude`**. Ahí arranca.

Ten en cuenta:

- El autor del issue **y** quien pone la etiqueta tienen que tener escritura. Para atender el issue de alguien sin ella, crea tú otro con sus palabras.
- Claude solo recibe el campo `Prompt`: ni el título ni los comentarios.
- Vale el texto que había al poner la etiqueta. Editarlo después no cambia nada.
- Para relanzar, quita la etiqueta y vuelve a ponerla. El issue no se cierra solo.

## Lanzarlo a mano

Desde la pestaña Actions (workflow `Claude`) o con `gh`:

```bash
gh workflow run claude.yml --ref master -f rama=<rama> -f prompt='<qué hay que hacer>'
gh run watch
```

A mano no hay ningún comentario: todo se ve en la pestaña Actions.

## Aplicar un plan

El plan tiene que estar subido a la rama. En el prompt de un issue:

```
/do-plan-aplicar agents_plans/<carpeta>/tareas.md
```

Un comentario del issue enseña el progreso y se va actualizando:

```
🟨🟨🟨🟨🟨🟨🟨🟨🟨🟨🟨🟨⬜⬜⬜⬜⬜⬜⬜⬜ 3/5 60%
Ahora: <la primera tarea pendiente>
- [✅] ...
- [ ] ...
```

| Línea de estado | Qué significa |
|---|---|
| `Ahora:` | Claude está trabajando en esa tarea |
| `Parado en:` | Esa tarea ha fallado (❌) |
| `Todo terminado` | Todas hechas |
| `Claude ha terminado con tareas pendientes` | Ha acabado sin completarlas |

- Hay que poner **la ruta del `.md`**. Sin ella, o si no existe o no tiene checks, no hay comentario de progreso, pero Claude se ejecuta igual.
- **Una tarea en ❌ no pone la ejecución en rojo.** Mira el comentario, no solo el color.
- Un plan ya aplicado no se repite. Para repetirlo, borra antes su `.aplicado.json` en la rama.

## Qué recibes al terminar

| Resultado | Dónde está |
|---|---|
| Los commits | En la rama |
| Gasto por modelo, resultado de cada comprobación y enlaces | Comentario del issue y resumen de la ejecución |
| Vídeos e informe de los tests e2e | Artefacto `e2e` de la ejecución (30 días): `gh run download <id> -n e2e` |
| Lo mismo, en una web | <https://logongas.github.io/prueba-bucle-ralph/> (pública, solo la última publicada, que puede ser de otra rama) |

El dinero que aparece es el precio de lista de la API. No es lo que se paga: se usa la suscripción del dueño.

Después de subir los cambios se ejecutan `just build`, `just test-offline-fast`, `just start` y `just test-online-slow` (los e2e). Si algo falla, la ejecución sale en rojo, **pero los cambios siguen en la rama**. La Action no lo corrige: relánzala con otro prompt.

## Si sale en rojo

| Job en rojo | Qué ha pasado | ¿Están los cambios en la rama? |
|---|---|---|
| `permiso` | Petición rechazada: falta permiso, el issue no tiene el formato o la rama no vale. El issue recibe un comentario con el motivo | No |
| `trabajar` | Falló la preparación de la máquina, Claude o el guardado | Solo si `subir` está en verde |
| `subir` | Conflicto o fallo del push | No. Los commits están en el artefacto `claude-bundle` |
| `comprobar` | No compila, no pasan los tests o no arranca | Sí |
| `pages` | No se publicó la web | Sí |
| `gasto` | No se pudo escribir el comentario del gasto | Solo si `subir` está en verde |

Los logs: `gh run view <id> --log-failed`, y el artefacto `claude-logs` (`gh run download <id> -n claude-logs`), que no existe si falla la compilación. La conversación de Claude no se guarda en ningún sitio.

## Límites

- Siempre usa Sonnet y trabaja sin pedir permiso para nada.
- No puede cambiar ficheros de `.github/workflows/`: GitHub rechaza ese push.
- Una sola orden no puede durar más de 10 minutos. GitHub corta el job a las 6 horas, y entonces se pierden los cambios.
- Dos ejecuciones sobre la misma rama van en cola.
- No se conversa con Claude en los comentarios.

## El token

Caduca al año. Lo crea o renueva el dueño en su ordenador:

```bash
claude setup-token
gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo logongas/prueba-bucle-ralph
```

No lo pegues nunca en un chat, un issue ni un fichero.

# Parte 2: para un agente que lo modifica

Antes de tocar nada, lee `AGENTS.md`, la página [claude-en-github.md](agents_wiki/comun/claude-en-github.md) y los ADR-05, 06 y 07 de [agents_wiki/comun/ADR.md](agents_wiki/comun/ADR.md). Este fichero es un resumen: si contradice al código, manda el código. Si cambias el comportamiento, actualiza la wiki y este fichero.

## Flujo

```
claude.yml            permiso ──► ejecutar (cola claude-<rama>)
claude-ejecutar.yml   trabajar ──► subir ──► comprobar ──► pages ──► gasto
```

| Job | Qué hace | Permisos del `GITHUB_TOKEN` |
|---|---|---|
| `permiso` | Comprueba quién lo pide, lee rama y prompt, deja el artefacto `claude-prompt` | `contents: read`, `issues: write` |
| `trabajar` | Prepara Ubuntu, instala skills, lanza Claude, lleva el progreso, deja `claude-bundle` y `gasto` | `contents: read`, `issues: write` |
| `subir` | Aplica el bundle a la rama (con rebase si ha avanzado) | `contents: write` |
| `comprobar` | En máquina limpia: compila, prueba, arranca y pasa los e2e | `contents: read` |
| `pages` | Publica portada, informe y vídeos | `pages: write`, `id-token: write` |
| `gasto` | Resumen y comentario del issue | `issues: write` |

El job `ejecutar` concede la suma de los permisos de los de dentro. Si añades un permiso a un job, añádelo también ahí.

## Ficheros

| Fichero | Qué es |
|---|---|
| `.github/workflows/claude.yml` | Entrada (`workflow_dispatch` e `issues: labeled`), permiso y cola |
| `.github/workflows/claude-ejecutar.yml` | Los cinco jobs de trabajo (`workflow_call`) |
| `.github/actions/preparar-ubuntu/action.yml` | JDK 25, Node 24, `just`, Chrome, `npm ci` y Chromium de Playwright |
| `.github/ISSUE_TEMPLATE/claude.yml` | Formulario del issue |
| `.github/claude/comprobar-permiso.sh` | Solo `write` o `admin`; cualquier duda es un no |
| `.github/claude/leer-peticion.sh` | Saca rama y prompt de las entradas o del cuerpo del issue |
| `.github/claude/instalar-skills.sh` | Skills de [agent-kit](https://github.com/logongas/agent-kit) (`master`) y `playwright-cli` |
| `.github/claude/ejecutar-claude.sh` | `claude -p` y sus instrucciones fijas (`--append-system-prompt`) |
| `.github/claude/progreso.py` | Comentario de progreso: `empezar`, `vigilar`, `acabar` |
| `.github/claude/test_progreso.py` | Tests de `progreso.py` |
| `.github/claude/guardar-cambios.sh` | Commitea lo pendiente y crea el bundle |
| `.github/claude/subir-cambios.sh` | Rebase y push, sin forzar |
| `.github/claude/extraer-gasto.sh` | Solo números y nombres de modelo del JSON de Claude |
| `.github/claude/resultado-claude.sh` | Decide si Claude ha fallado |
| `.github/claude/comprobar-arranque.sh` | `just info` y las dos URL con 200 |
| `.github/claude/resumen-comprobacion.sh` | Resultado de cada paso de `comprobar` |
| `.github/claude/artefacto-e2e.sh` | Limpia vídeos viejos y quita enlaces simbólicos |
| `.github/claude/portada.sh` | Sitio de GitHub Pages |
| `.github/claude/comentario-gasto.sh` | Markdown del comentario final |

Cada script explica sus variables de entorno en la cabecera.

## Lo que la Action necesita del proyecto

Todo pasa por las recetas de `just` (`justfile` y `scripts/`): `build`, `test-offline-fast`, `start`, `info`, `test-online-slow` y `stop`. Si cambias su nombre o su comportamiento, cambia también el workflow.

- Puertos fijos 8080 y 4200 (ADR-04). Están en `comprobar-arranque.sh` y en el código de la app.
- `just info` devuelve `.services.back.running` y `.services.front.running`.
- Los e2e están en `cliente/e2e/`, con `cliente/playwright.config.ts`. `scripts/test-online-slow.sh` le pasa `E2E_BASE_URL` y deja los vídeos en `.run/videos/`.
- El informe de Playwright queda en `cliente/playwright-report/`.
- `.run/` es una carpeta oculta: `upload-artifact` necesita `include-hidden-files: true`.

## Reglas que no se rompen

1. El permiso se comprueba antes de leer la petición. Ante un error, no.
2. El prompt, la rama y cualquier texto de fuera **nunca** van en un `${{ }}` dentro de un `run:`. Se pasan por `env:` o se leen con `jq`, entre comillas.
3. Claude no recibe el `GITHUB_TOKEN`: en `trabajar` solo está en el `env:` de los dos pasos del progreso, y el checkout de la rama lleva `persist-credentials: false`.
4. El token de Claude solo está en el `env:` del paso que lo lanza.
5. Logs, artefactos, comentarios y web son públicos: nada de conversación de Claude ni `--verbose`.
6. `permissions: {}` en cada workflow y lo mínimo en cada job.
7. Actions fijadas por SHA, con la versión en un comentario. `agent-kit` y `playwright-cli` se cogen en su última versión a propósito.
8. Scripts y actions propias salen de la rama por defecto (`ci/`), no de la rama de trabajo (`proyecto/`).
9. `comprobar` ejecuta código de la rama de trabajo: no le des secretos ni permisos de escritura.

## Trampas

- **Un cambio en un `.sh`, en `progreso.py` o en `preparar-ubuntu` no surte efecto hasta que está en `master`**, aunque lances la Action sobre otra rama (regla 8).
- Los YAML salen de la rama del evento: `master` para los issues y la de `--ref` a mano. El botón de lanzar y las etiquetas solo funcionan si el workflow está en `master`.
- El environment `github-pages` solo admite ejecuciones desde `master`: con otro `--ref`, `pages` sale en rojo.
- Claude corre con `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`. No lo quites: con `claude -p`, los subagentes en segundo plano quedan a medias.
- `ejecutar-claude.sh` acaba bien aunque Claude falle, para que se guarden los cambios. El fallo lo decide `resultado-claude.sh`.
- `progreso.py` nunca hace fallar la ejecución y depende del formato de checks de `/do-plan-aplicar` (`- [ ]`, `- [✅]`, `- [❌]`).
- El formulario: no cambies las etiquetas `Rama` y `Prompt` ni su orden, y no le añadas `labels:`.
- Las instrucciones del Claude de la nube están en `ejecutar-claude.sh`, no solo en `AGENTS.md`.
- GitHub Pages y la etiqueta `claude` son configuración de GitHub: no están en el código.

## Cómo probar

En local, sin gastar suscripción:

```bash
python3 -B -m unittest discover -s .github/claude
shellcheck .github/claude/*.sh
actionlint     # si está instalado; puede no conocer "queue" en concurrency
```

Cada script se puede lanzar suelto con sus variables. Por ejemplo, el comentario del gasto:

```bash
GITHUB_SERVER_URL=https://github.com GITHUB_REPOSITORY=a/b GITHUB_RUN_ID=1 \
  bash .github/claude/comentario-gasto.sh
```

Un workflow solo se comprueba de verdad en GitHub. Gasta de la suscripción y sube código, así que **pide permiso al dueño antes**. Se hace con una rama desechable (`prueba-claude`), prompts pequeños, sin `--force`, y al acabar se borra la rama y se cierran los issues de prueba.

## De dónde sale

| Plan (en `agents_plans/`) | Qué hizo |
|---|---|
| `20261223-001334-0-just-y-test-e2e/tareas.md` | Recetas de `just`, fuera la fábrica y primer test e2e con vídeo |
| `20261223-010453-0-claude-en-github-actions/tareas.md` | La Action: a mano, desde issue, comprobación, gasto, e2e y Pages |
| `20261223-010453-0-claude-en-github-actions/progreso-en-el-issue.md` | Skills de agent-kit y comentario de progreso |

Los planes cuentan la intención y lo descartado de entonces; no describen necesariamente cómo está hoy. Por ejemplo, piden subir a `developer` y `master` y dejarlas iguales, pero la rama principal es ahora `master` (`agents.config.json`) y `developer` va un commit por detrás.
