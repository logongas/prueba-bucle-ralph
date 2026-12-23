---
description: GitHub Action que lanza Claude Code con un prompt sobre una rama (a mano o desde un issue con la etiqueta claude), prueba el resultado, comenta el gasto y publica los vídeos e2e en GitHub Pages.
---

# Claude Code en GitHub Actions

Poder pedirle a Claude, desde GitHub, un cambio en una rama del proyecto. La Action lo programa, lo sube, lo prueba, dice cuánto ha costado y publica el vídeo de los tests e2e para verlo desde cualquier navegador.

## Intención

Hoy, para que Claude cambie el proyecto hay que abrirlo en un ordenador preparado. No hay ningún workflow de GitHub Actions en el repositorio. Se quiere lanzar ese trabajo desde GitHub, primero a mano y después creando un issue, y ver el resultado sin instalar nada.

**Lo más importante es la seguridad.** El repositorio es público y cualquiera puede crear un issue. Hay que impedir que alguien sin permiso de escritura consiga que Claude se ponga a programar, gastando la suscripción del dueño y cambiando el código. Quienes tienen escritura son de confianza: no se intenta proteger el proyecto de ellos.

## Contexto

### El repositorio

- `logongas/prueba-bucle-ralph`, público, con tres colaboradores con escritura (uno es admin). La rama por defecto es `master`, y es idéntica a `developer` (comprobado el 23-12-2026). Ninguna está protegida.
- No hay carpeta `.github/`, ni secretos, ni GitHub Pages activado. El permiso por defecto del `GITHUB_TOKEN` es `read`.
- GitHub solo atiende el evento `issues`, y solo ofrece el botón de lanzar a mano, si el workflow está en la rama por defecto. Por eso tiene que estar en `master`, además de en `developer`.

### Lo que necesita el proyecto

- JDK 25 (`servidor/pom.xml`), Maven por wrapper, Node 24 (vale `^20.19`, `^22.12` o `>=24`), `just`, Google Chrome para Karma y el Chromium de Playwright. No hay base de datos ni Docker.
- Puertos fijos 8080 y 4200 (ADR-04 de `agents_wiki/comun/ADR.md`).
- Recetas del `justfile` que se usan: `build`, `start`, `info`, `stop`, `test-offline-fast` y `test-online-slow`. Las demás de test no están implementadas y fallan.
- `just test-online-slow` exige la app arrancada. Deja un vídeo por test en `.run/videos/<test>.webm` (ahora dos), también si falla, y el informe HTML en `cliente/playwright-report/`.
- `.run` es una carpeta oculta: `actions/upload-artifact` la ignora si no se le pone `include-hidden-files: true`.
- Los skills `do-*` y `k-*` están en el ordenador del dueño, no en el repositorio: el Claude de la Action no los tiene.

### Lo comprobado al planificar

- **Informe de Playwright**: `npx playwright show-report` solo sirve por web la carpeta `cliente/playwright-report/`. Copiada a una subcarpeta de un servidor web cualquiera, abre bien y reproduce los vídeos, que lleva en `data/`. Se puede publicar tal cual en Pages.
- **Permiso de un desconocido**: `gh api repos/logongas/prueba-bucle-ralph/collaborators/octocat/permission` devuelve `read`, y el del dueño, `admin`. En `.permission` GitHub da `admin`, `write`, `read` o `none`; el rol maintain sale como `write` y triage, como `read`.
- **Autenticación** ([documentación](https://code.claude.com/docs/en/authentication)): `claude setup-token` abre el navegador en el ordenador del dueño y da un token de su suscripción que dura un año. Claude Code lo lee de la variable `CLAUDE_CODE_OAUTH_TOKEN`. No vale con `--bare`, y `ANTHROPIC_API_KEY` tiene prioridad sobre él, así que esa variable no debe existir.
- **Gasto** ([documentación](https://code.claude.com/docs/en/headless)): con `--output-format json`, el resultado trae `total_cost_usd` y `modelUsage`, con `costUSD`, `inputTokens`, `outputTokens`, `cacheReadInputTokens` y `cacheCreationInputTokens` por modelo. Si `is_error` es `true`, ha fallado, aunque `subtype` diga `success`.
- **Cola** ([documentación](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency)): por defecto, un grupo de `concurrency` solo guarda una ejecución en espera y cancela la anterior; con `queue: max` guarda hasta 100.

## Antes de empezar: lo que hace el dueño

Sin esto la fase 1 no se puede probar. El token no se pega nunca en un chat, un issue ni un fichero.

1. Ejecutar `claude setup-token` en su ordenador y aprobarlo en el navegador.
2. Ejecutar `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo logongas/prueba-bucle-ralph` y pegar el token cuando lo pida.

El token caduca al año: entonces se repiten los dos pasos.

## Diseño

### Ficheros

| Fichero | Qué es |
|---|---|
| `.github/workflows/claude.yml` | La entrada: `workflow_dispatch` y, desde la fase 2, `issues`. Decide si se puede ejecutar y llama al siguiente |
| `.github/workflows/claude-ejecutar.yml` | El trabajo (`workflow_call`). Está aparte para que la cola por rama lo cubra entero |
| `.github/actions/preparar-ubuntu/action.yml` | Instala lo que necesita el proyecto. Lo usan los dos jobs que compilan |
| `.github/claude/*.sh` | Los pasos con lógica, para poder probarlos en local |
| `.github/ISSUE_TEMPLATE/claude.yml` | El formulario del issue (fase 2) |

### Jobs

```
claude.yml            permiso ──► ejecutar (llama a claude-ejecutar.yml; cola por rama)
claude-ejecutar.yml   trabajar ──► subir ──► comprobar ──► pages ──► gasto
```

| Job | Qué hace | Permisos del `GITHUB_TOKEN` | Token de Claude |
|---|---|---|---|
| `permiso` | Comprueba quién lo pide, saca la rama y el prompt y mira que la rama exista | `contents: read`, `issues: write` (para explicar un rechazo) | No |
| `trabajar` | Prepara Ubuntu, lanza Claude y guarda sus commits como artefacto | `contents: read` | Sí, solo en el paso de Claude |
| `subir` | Sube los commits a la rama | `contents: write` | No |
| `comprobar` | En una máquina limpia, con lo subido: compila, prueba, arranca y pasa los e2e | `contents: read` | No |
| `pages` | Publica la portada, el informe y los vídeos | `pages: write`, `id-token: write` | No |
| `gasto` | Comenta en el issue o escribe en el resumen | `issues: write` | No |

Se sube antes de comprobar porque los cambios se suben siempre, fallen o no las pruebas, y así no se pierden si las pruebas se atascan. La ejecución sale en rojo si falla `comprobar`.

### Reglas de seguridad

Valen para todas las fases:

1. Solo se ejecuta si el permiso es `write` o `admin`. Cualquier otro valor, o un error al consultarlo, es un no.
2. El prompt, la rama y cualquier texto del issue **nunca** van en un `${{ }}` dentro de un `run:`. Se leen con `jq` de `$GITHUB_EVENT_PATH` o se pasan por `env:`, y siempre entre comillas.
3. Se usa el texto del issue que trae el evento al poner la etiqueta, no el actual: una edición posterior no cuenta.
4. A Claude no se le pasan comentarios del issue, ni se le da el `GITHUB_TOKEN`: el `actions/checkout` de `trabajar` lleva `persist-credentials: false`.
5. El token de Claude solo está en el `env:` del paso que lo lanza.
6. El log de un repositorio público es público: no se vuelca en él ni en un artefacto la conversación de Claude, y no se usa `--verbose`.
7. `permissions: {}` en cada workflow, y en cada job solo lo de la tabla. El job que llama a `claude-ejecutar.yml` tiene que conceder la suma de lo que piden los jobs de dentro.
8. Las actions de terceros y las de GitHub se fijan por el SHA completo de su commit, con la versión en un comentario.
9. Los `.sh` se cogen siempre de la rama por defecto, no de la rama de trabajo, que puede no tenerlos o haberlos cambiado. Por eso se hacen dos checkouts: `ci/` (rama por defecto) y `proyecto/` (rama de trabajo).

## Fases

1. [Lanzarla a mano](tareas-001.md): se lanza con una rama y un prompt, Claude cambia el código y queda subido a esa rama.
2. [Lanzarla desde un issue](tareas-002.md): un issue de alguien con escritura, con la etiqueta `claude`, hace lo mismo. Uno de un desconocido no.
3. [Tests y arranque](tareas-003.md): lo subido se compila, se prueba y se arranca, y la ejecución sale en rojo si falla.
4. [Gasto](tareas-004.md): el issue recibe un comentario con dinero y tokens por modelo.
5. [Tests e2e](tareas-005.md): se pasan los e2e y sus vídeos quedan como artefacto.
6. [GitHub Pages](tareas-006.md): los vídeos y el informe se ven en una página pública.

### Cómo se prueba cada fase

Un workflow solo se comprueba ejecutándolo en GitHub. El dueño autoriza a quien aplique el plan a:

- subir los ficheros de este plan a `developer` y a `master`, dejándolas iguales. Antes, `git fetch`, y nunca `--force`;
- crear desde `developer` la rama `prueba-claude`, lanzar la Action sobre ella y crear issues de prueba;
- al acabar cada fase, borrar esa rama y cerrar esos issues.

Los prompts de prueba son pequeños, porque gastan de la suscripción. Se lanza con `gh workflow run claude.yml --ref master -f rama=prueba-claude -f prompt='...'` y se sigue con `gh run watch`.

## Decisiones

- **El token es el de la suscripción, en un secreto normal del repositorio.** Quienes tienen escritura podrían llegar a leerlo; el dueño confía en ellos.
- **La rama se indica junto al prompt, y Claude trabaja y sube directamente a ella**, sin pull request.
- **Si la rama no existe, falla** antes de gastar. No se crea.
- **La señal es la etiqueta `claude`, y tienen que tener escritura quien la pone y el autor del issue.** Así un desconocido no puede escribir el prompt, ni siquiera escondido en un comentario HTML. **Candidata a ADR** (`agents_wiki/comun/ADR.md`).
- **La etiqueta se queda puesta.** Para relanzar un issue se quita y se vuelve a poner.
- **El issue indica la rama y el prompt con un formulario** de dos campos obligatorios. El formulario no pone la etiqueta.
- **Los cambios se suben aunque fallen las pruebas**, y la ejecución sale en rojo.
- **Siempre Sonnet** (`--model sonnet`), sin campo para elegirlo.
- **Claude puede hacer todo sin preguntar** (`--dangerously-skip-permissions`): la máquina es desechable y el prompt es de alguien con escritura.
- **Se instala Claude Code y se usa `claude -p`**, no la action oficial. **Candidata a ADR.**
- **Sin tope propio de tiempo ni de dinero.** Solo corta GitHub, a las 6 horas; en ese caso se pierden los cambios y el dato del gasto. El dueño lo sabe.
- **El gasto** se da por modelo, con total, turnos y duración. Es precio de lista de la API: con suscripción es una referencia, no lo que se paga.
- **En Pages, solo la última ejecución**, con una portada que enlaza al informe de Playwright y a cada vídeo. El comentario del issue enlaza además a su propia ejecución, que conserva sus artefactos.
- **Dos ejecuciones sobre la misma rama van en cola.**
- **Si la rama ha cambiado mientras Claude trabajaba**, se hace un rebase. Si hay conflicto no se fuerza: la ejecución falla y los commits quedan en el artefacto.
- **Los artefactos se guardan 30 días. El issue no se cierra solo. Un rechazo se explica en un comentario.**

## Documentación

Página nueva `agents_wiki/comun/claude-en-github.md` (`type: tecnico`), enlazada en `index.md`. Se crea en la fase 1 y crece en cada una:

- **Fase 1**: qué hace, cómo se lanza a mano, el secreto y cómo se renueva, los jobs y sus permisos, y las reglas de seguridad. ADR nuevo en `agents_wiki/comun/ADR.md`:

  > ## ADR-05 · Claude se lanza en GitHub Actions con `claude -p`, no con la action oficial
  >
  > **Contexto:** `anthropics/claude-code-action` ya sabe lanzar Claude Code en un workflow.
  > **Decisión:** el workflow instala Claude Code y ejecuta `claude -p`, y el push lo hace otro job.
  > **Alternativas descartadas:** `claude-code-action`: no comprueba el permiso del autor del issue, solo el de quien lanza, y está pensada para crear sus propias ramas y comentarios.
  > **Consecuencias:** la comprobación de permisos y el comentario del gasto son código nuestro, en `.github/claude/`, y hay que mantenerlos.

- **Fase 2**: cómo se lanza desde un issue y qué pasa si se rechaza. ADR nuevo:

  > ## ADR-06 · Un issue solo lanza a Claude si su autor y quien pone la etiqueta tienen escritura
  >
  > **Contexto:** el repositorio es público y cualquiera puede crear un issue, cuyo texto es el prompt.
  > **Decisión:** la señal es la etiqueta `claude`, y el workflow consulta a GitHub el permiso de las dos personas antes de arrancar Claude.
  > **Alternativas descartadas:** fiarse solo de la etiqueta: un desconocido podría esconder instrucciones en el texto y que alguien la pusiera sin verlas.
  > **Consecuencias:** para atender el issue de un desconocido, alguien con escritura crea otro con sus palabras.

- **Fases 3 a 6**: qué se comprueba y qué significa el rojo; cómo se lee el gasto; dónde quedan los vídeos; y la dirección de Pages, que es pública y solo tiene la última ejecución. En la 5, `agents_wiki/comun/desarrollo.md` (sección «Tests e2e») enlaza a la página nueva.

El número de los ADR es el siguiente libre al aplicar.

## Dudas pendientes

Nada que tenga que decidir el dueño. Se comprueba al aplicar:

- Si el `GITHUB_TOKEN` con `contents: read` puede consultar el permiso de un colaborador. Si no, se busca el permiso mínimo que lo permita; no se quita la comprobación.

## Descartado

- **Action oficial `claude-code-action`**: ver ADR-05.
- **API key de Anthropic**: se paga aparte, y el dueño quiere usar su suscripción.
- **Environment con el secreto y ramas protegidas**, o aprobar cada ejecución: protegen de quienes ya tienen escritura, que no es el problema.
- **Pull request, o una rama nueva por ejecución**: el dueño quiere que se suba a la rama que indica.
- **La rama en la primera línea del issue**: es fácil equivocarse al escribirla.
- **No subir si fallan las pruebas**: el dueño prefiere tener los cambios en la rama.
- **Elegir modelo, lista cerrada de herramientas y tope de tiempo**: descartados por el dueño.
- **Unir los vídeos en uno**: el informe de Playwright ya enseña cada uno con su test.
- **Guardar en Pages todas las ejecuciones o las últimas 20**: basta la última.

## Fuera de alcance

- Que Claude corrija lo que falle en el job `comprobar`: se relanza con otro prompt.
- Que Claude cambie ficheros de `.github/workflows/`: GitHub rechaza ese push con el `GITHUB_TOKEN`.
- Conversar con Claude en los comentarios del issue.
- Las recetas de test sin implementar.
