---
type: tecnico
description: "Cómo se lanza Claude Code desde GitHub Actions sobre una rama, a mano o desde un issue, y cuándo se rechaza; cómo se aplica un plan desde un issue y el comentario con su progreso; los skills de agent-kit; el secreto y cómo se renueva, los jobs y sus permisos, dónde quedan los cambios, qué se comprueba después, los tests e2e y el artefacto con sus vídeos, la web pública en GitHub Pages, el comentario del gasto y qué significa su dinero, qué significa una ejecución en rojo, dónde están los logs y las reglas de seguridad"
tags: []
---

# Claude en GitHub Actions

El workflow `Claude` pide desde GitHub un cambio en una rama: Claude Code lo programa en una máquina de GitHub y los commits se suben directamente a esa rama, sin pull request. Después, en otra máquina, se comprueba que lo que ha quedado en la rama compila, pasa los tests, arranca y supera los [tests e2e](#tests-e2e), cuyos vídeos e informe se publican en [una web pública](#la-web-en-github-pages), y al final se dice [lo que ha costado](#el-gasto). Se usa `claude -p`, no la action oficial (ADR-05 de [ADR.md](ADR.md)).

## Cómo se lanza

A mano o desde un issue. En los dos casos se indican una rama y un prompt. La rama tiene que existir: no se crea, y si no existe la ejecución falla antes de lanzar Claude. Dos ejecuciones sobre la misma rama van en cola.

### A mano

Desde la pestaña Actions de GitHub (workflow `Claude`) o con `gh`:

```bash
gh workflow run claude.yml --ref master -f rama=<rama> -f prompt='<qué hay que hacer>'
gh run watch
```

- Las dos entradas son obligatorias.
- Solo lo puede lanzar quien tiene permiso de escritura en el repositorio.

### Desde un issue

1. Se crea un issue con el formulario `Claude` (`.github/ISSUE_TEMPLATE/claude.yml`), que pide `Rama` y `Prompt`. Crearlo no lanza nada.
2. Se le pone la etiqueta `claude`. Esa es la señal: el formulario no la pone. Con cualquier otra etiqueta no se ejecuta ningún job.

- **El autor del issue y quien pone la etiqueta tienen que tener permiso de escritura** (ADR-06 de [ADR.md](ADR.md)). Para atender el issue de alguien que no la tiene, quien la tiene crea otro con sus palabras.
- Claude recibe solo el campo `Prompt`: ni el título ni los comentarios. Vale el texto que tenía el issue al ponerle la etiqueta; lo que se edite después no cuenta, tampoco en un re-run.
- La etiqueta se queda puesta y el issue no se cierra. Para relanzarlo, se quita la etiqueta y se vuelve a poner.
- El workflow lee el texto del issue, no el formulario: un issue escrito sin él vale si tiene una línea `### Rama`, su valor, una línea `### Prompt` y su valor (`.github/claude/leer-peticion.sh`).
- El resultado se ve en la pestaña Actions y en la rama. El issue recibe un comentario con [el gasto y el resultado](#el-gasto) o, si la petición se rechaza, con el motivo. Si el prompt aplica un plan, recibe además otro con [su progreso](#aplicar-un-plan-desde-un-issue).

### Aplicar un plan desde un issue

El plan tiene que estar subido a la rama. En el `Prompt` se pone `/do-plan-aplicar` y, después, la ruta de su `.md` desde la raíz del repositorio. Mientras Claude trabaja, un comentario del issue enseña por dónde va:

- Una barra general de 20 cuadros, con las tareas hechas, el total y el porcentaje: 🟩 si está todo hecho, 🟥 si hay alguna tarea fallida y 🟨 en los demás casos.
- Una línea de estado: `Ahora:` (la primera tarea pendiente), `Parado en:` (la tarea en ❌), `Todo terminado` o `Claude ha terminado con tareas pendientes`.
- Las tareas con su check (`[ ]`, `[✅]` o `[❌]`). Si el plan está repartido en fases (`X-001.md`, `X-002.md`...), cada una con su título y su barra.
- El enlace a la ejecución.

Es un comentario por ejecución: se crea antes de que Claude empiece, se edita cuando cambian los checks (se miran cada 10 segundos) y se deja en su estado final, también si Claude falla o se cancela la ejecución. Al relanzar el issue se crea otro.

**No hay comentario de progreso**, y Claude se ejecuta igual, si la ejecución se lanza a mano, si detrás de `/do-plan-aplicar` no hay la ruta de un `.md` (vale la primera), si ese fichero no existe en la rama o queda fuera del repositorio, o si ni el plan ni sus fases tienen checks. Si GitHub no deja crear o editar el comentario, se avisa en el log y el trabajo sigue: el progreso nunca hace fallar la ejecución.

- **Una tarea que falla (❌) no pone la ejecución en rojo** (ver [Qué significa el rojo](#qué-significa-el-rojo)). El fallo se ve en el comentario y en los checks del plan en la rama.
- **Un plan ya aplicado no se vuelve a aplicar**: si tiene su `.aplicado.json` definitivo (el que no empieza por punto), Claude para sin hacer nada. Para repetirlo hay que borrar antes ese fichero en la rama.

### Rechazos

Claude no llega a arrancar, la ejecución sale en rojo y, si venía de un issue, este recibe un comentario con el motivo y el enlace a la ejecución, sin repetir nada del texto del issue. Pasa cuando:

- no se puede confirmar el permiso de escritura de alguno de los que tienen que tenerlo;
- el issue no tiene el formato del formulario, o la rama o el prompt están vacíos;
- el nombre de la rama no es válido o la rama no existe;
- falla la preparación de la petición.

El rechazo a alguien sin escritura se puede ver creando un issue desde una cuenta sin ella y poniéndole la etiqueta desde una que la tenga. No se ha probado con una cuenta real: la comprobación se ha probado en local con `comprobar-permiso.sh`.

### En los dos casos

- **El prompt es público**: el repositorio lo es, GitHub imprime las entradas de un lanzamiento a mano en el log de los jobs y el prompt queda además en el artefacto `claude-prompt`. No se pone en él nada secreto.
- GitHub solo ofrece el botón de lanzar a mano, y solo atiende las etiquetas de los issues, si el workflow está en la rama por defecto, `master`.

Claude usa siempre el modelo Sonnet y no pide permiso para nada (`--dangerously-skip-permissions`). Se le indica que lea `AGENTS.md`, que no tiene a quién preguntar, que compruebe su trabajo con las recetas de `just` y que no haga push ni cambie de rama; y, si aplica un plan, que no abra `agent-progress`, que pare si el plan ya está aplicado y que marque cada tarea en cuanto la termine (`.github/claude/ejecutar-claude.sh`). Se lanza sin tareas en segundo plano (`CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`), porque con `claude -p` y subagentes en segundo plano el principal espera de más o los deja a medias; a cambio, una orden no puede durar más que el tiempo máximo de la herramienta de bash (10 minutos). No hay tope propio de tiempo ni de gasto. El gasto va contra la suscripción del dueño.

## Skills

Claude tiene los skills globales de [agent-kit](https://github.com/logongas/agent-kit), entre ellos `do-plan-aplicar`. Antes de lanzarlo, `.github/claude/instalar-skills.sh` clona ese repositorio, enlaza en `$HOME/.claude/skills/` cada carpeta de `skills/global/` que tenga `SKILL.md` e instala el comando `playwright-cli`, que usan las tareas de tests e2e. Se hace en todas las ejecuciones, sea cual sea el prompt.

- Se usa lo que haya subido en la rama `master` de `agent-kit` en ese momento: un cambio en un skill no llega a la Action hasta que se sube. El log del paso dice qué commit se ha usado.
- Si no se pueden instalar, la ejecución falla antes de lanzar Claude, sin gastar.

## Qué pasa con los cambios

- Lo que Claude deja sin commitear se commitea (`.github/claude/guardar-cambios.sh`) como `chore: Cambios de Claude que quedaban sin commitear`.
- Los commits nuevos se guardan 30 días en el artefacto `claude-bundle` (un `git bundle` con la referencia `refs/claude/resultado`), y desde él se suben a la rama (`.github/claude/subir-cambios.sh`). Si Claude no deja ninguno, no es un error.
- Si Claude falla (`.github/claude/resultado-claude.sh`), la ejecución sale en rojo, pero lo que haya dejado se sube igual.
- Si la rama ha avanzado mientras Claude trabajaba, se hace un rebase. Si hay conflicto no se fuerza nada: la ejecución falla y los commits quedan en el artefacto. Tampoco se sube si Claude deja commits distintos en la rama de trabajo y fuera de ella.
- GitHub rechaza que se suban con el `GITHUB_TOKEN` cambios en `.github/workflows/`: esos no se pueden pedir a Claude por aquí.

## Qué se comprueba

El job `comprobar` de `claude-ejecutar.yml` corre después de `subir`, en una máquina limpia, sobre el commit que ha quedado en la rama (si Claude no ha dejado commits, el último de la rama). Los cambios ya están subidos: la comprobación no los deshace, solo decide el color de la ejecución. Como ejecuta código de la rama de trabajo, no recibe secretos y su `GITHUB_TOKEN` solo puede leer.

| Paso | Qué hace | Cuándo se ejecuta |
|------|----------|-------------------|
| Compilar | `just build` | Si la máquina se ha preparado bien |
| Tests | `just test-offline-fast` | Si compila |
| Arrancar | `just start` | Si compila, aunque fallen los tests |
| Responde | `just info` da `running: true` en `back` y `front`, y `http://localhost:8080/health` y `http://localhost:4200` responden 200 (`.github/claude/comprobar-arranque.sh`) | Si arranca |
| Tests e2e | `just test-online-slow` | Si arranca, aunque hayan fallado los tests o el paso `Responde` |

Al final se ejecuta siempre `just stop`.

El resultado de cada paso (`bien`, `mal` o `no ejecutado`) queda en una tabla en el resumen de la ejecución y en las salidas del job (`.github/claude/resumen-comprobacion.sh`), de donde lo coge el [comentario del gasto](#el-gasto).

`comprobar` se ejecuta siempre que `subir` acabe bien, también si Claude ha fallado. Si `subir` falla o no llega a ejecutarse, no hay comprobación.

### Tests e2e

Son los de [Desarrollo](desarrollo.md#tests-e2e), contra la app que se acaba de arrancar. Si alguno falla, `comprobar` sale en rojo.

Si se han ejecutado, hayan pasado o no, la ejecución guarda 30 días el artefacto `e2e`, con:

- `.run/videos/`: un `.webm` por test. Es una carpeta oculta: al descomprimir puede no verse.
- `cliente/playwright-report/`: el informe de Playwright, que se abre por su `index.html`.

Para descargarlo desde el navegador hay que haber entrado en GitHub. Está en la página de la ejecución y lo enlaza el [comentario del gasto](#el-gasto). También se baja con:

```bash
gh run download <id> -n e2e
```

Antes de los e2e se borran los vídeos y el informe que hubiera en la rama, y antes de subirlos se quitan los enlaces simbólicos (`.github/claude/artefacto-e2e.sh`). Como el repositorio es público, lo que se ve en los vídeos y en el informe no es secreto.

## La web en GitHub Pages

La dirección es <https://logongas.github.io/prueba-bucle-ralph/>. **Es pública**: se abre sin cuenta de GitHub. **Solo tiene la última ejecución publicada**: cada publicación sustituye entera a la anterior. Las anteriores se ven en el artefacto `e2e` de su ejecución, mientras dure.

El job `pages` de `claude-ejecutar.yml`, entre `comprobar` y `gasto`, crea el sitio a partir del artefacto `e2e` (`.github/claude/portada.sh`) y lo publica. El sitio tiene:

- Una portada con la rama, el commit, la fecha, si los e2e han pasado, un enlace a la ejecución, otro al informe y cada vídeo, para verlo en la propia página. No carga nada de fuera.
- `informe/`: el informe de Playwright tal cual.
- `videos/`: los `.webm`.

Cuándo se publica:

- Si el artefacto `e2e` se ha subido con el informe, aunque los e2e hayan fallado. Si no, `pages` no se ejecuta y **queda publicado lo anterior**, así que la web puede ser de otra ejecución y de otra rama. La portada dice de cuál.
- Las publicaciones de todas las ramas van en una sola cola (grupo de `concurrency` `pages`) y queda la última en llegar, que no es necesariamente la última que se lanzó. Un re-run que llegue a `pages` vuelve a publicar la suya.
- Un navegador puede enseñar durante unos minutos la versión anterior, por la caché: se recarga la página.

En el repositorio, GitHub Pages tiene como origen GitHub Actions, y el environment `github-pages`, que usa el job, solo admite ejecuciones desde `master`. Es configuración de GitHub, no está en el código. Una ejecución lanzada a mano con otra `--ref` no puede publicar y `pages` sale en rojo.

## El gasto

El job `gasto`, el último de `claude-ejecutar.yml`, escribe un texto en el resumen de la ejecución y, si venía de un issue, lo publica además como comentario, uno nuevo por cada ejecución (`.github/claude/comentario-gasto.sh`). Se ejecuta aunque fallen los demás jobs, pero no si la ejecución se cancela ni si la petición se rechaza.

Lleva:

- Un aviso si Claude ha terminado con error.
- Una tabla con una fila por modelo, de más a menos caro, y otra de total: dinero en dólares (4 decimales) y tokens de entrada, de salida, de caché leída y de caché escrita. Claude Code puede usar por dentro otros modelos además de Sonnet, y salen también.
- Los turnos y la duración de Claude.
- Cómo han acabado `subir` y `comprobar`, y cada paso de `comprobar` (`bien`, `mal` o `no ejecutado`).
- Enlaces al commit que ha quedado en la rama (aunque Claude no haya dejado ninguno nuevo), a la ejecución y al artefacto `e2e` (ver [Tests e2e](#tests-e2e)). Si no hay artefacto, lo dice.
- Si `pages` ha publicado, el enlace a [la web](#la-web-en-github-pages), avisando de que es pública y enseña siempre la última ejecución publicada. Si no ha publicado, no dice nada de ella.

### Qué significa el dinero

- **Es el precio de lista de la API, no lo que se paga**: Claude va con la suscripción del dueño. Sirve de referencia para comparar ejecuciones.
- El total es la suma de las filas ya redondeadas, para que cuadre a la vista. Puede diferir del `total_cost_usd` que da Claude, que solo se enseña cuando no hay desglose por modelo.
- Un dato que falta sale como `—` y no cuenta en el total.

### De dónde sale y cuándo no se conoce

`trabajar` saca del JSON de Claude solo los números, si ha terminado con error y los nombres de los modelos (`.github/claude/extraer-gasto.sh`), y los guarda 30 días en el artefacto `gasto` (fichero `gasto.json`), también si Claude ha fallado. El texto que escribe Claude no se guarda.

- Si Claude no deja un resultado, no hay artefacto y el gasto no se conoce, aunque haya gastado.
- Si GitHub corta el job a las 6 horas, se pierden los cambios y el dato del gasto.

## Qué significa el rojo

La ejecución sale en rojo si falla cualquier job. Una tarea de un plan que acaba en ❌ no hace fallar ninguno si Claude termina bien y el código pasa las comprobaciones: la ejecución sale en verde, y el fallo solo se ve en el [comentario de progreso](#aplicar-un-plan-desde-un-issue) y en los checks de la rama. Además, el rojo por sí solo no dice si los cambios están en la rama. Lo dice el job que ha fallado:

| Job en rojo | Qué ha pasado | ¿Están los cambios en la rama? |
|-------------|---------------|--------------------------------|
| `permiso` | La petición se ha rechazado (ver [Rechazos](#rechazos)) | No: Claude no ha arrancado |
| `trabajar` | Ha fallado la preparación de la máquina (incluida la instalación de los [skills](#skills)), Claude o el guardado de sus commits | Solo si `subir` está en verde |
| `subir` | Conflicto en el rebase o el push no ha funcionado | No. Si Claude ha dejado commits, están en el artefacto `claude-bundle` |
| `comprobar` | Lo que hay en la rama no compila, no pasa los tests o los e2e o no arranca, o ha fallado la preparación de la máquina | Sí |
| `pages` | No se ha podido crear o publicar la [web](#la-web-en-github-pages) | Sí |
| `gasto` | No se ha podido escribir el gasto en el resumen o en el issue | Solo si `subir` está en verde |

La Action no corrige lo que falle en `comprobar`: se vuelve a lanzar con otro prompt.

## Dónde están los logs

- El log de cada job, en la pestaña Actions o con `gh run view <id> --log-failed`. La salida de los tests, también la de los e2e, sale ahí.
- El artefacto `claude-logs` (30 días) tiene los `.run/*.log` de `comprobar`: `test-servidor.log`, `test-cliente.log`, `back.log` y `front.log` (ver [Desarrollo](desarrollo.md#logs)). Se baja con `gh run download <id> -n claude-logs`.
- **Si falla la compilación no hay artefacto `claude-logs`**: `just build` no escribe en `.run/`, y el error está en el log del job `comprobar`.
- Los avisos del comentario de progreso salen en el log de `trabajar`, en los pasos `Empezar el progreso` y `Acabar el progreso`.
- La conversación de Claude no queda en ningún log ni artefacto. Si Claude falla, el log de `trabajar` dice solo el motivo.

## El secreto

Claude se autentica con el token de la suscripción del dueño, guardado en el secreto del repositorio `CLAUDE_CODE_OAUTH_TOKEN`. Caduca al año. Para crearlo o renovarlo, el dueño, en su ordenador:

1. `claude setup-token`, y lo aprueba en el navegador.
2. `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo logongas/prueba-bucle-ralph`, y pega el token cuando lo pide.

El token no se pega nunca en un chat, un issue ni un fichero.

## Cómo está hecho

| Fichero | Qué es |
|---------|--------|
| `.github/workflows/claude.yml` | La entrada, a mano (`workflow_dispatch`) o desde un issue (`issues`, al etiquetar): comprueba quién lo pide y llama al siguiente, con una cola por rama |
| `.github/workflows/claude-ejecutar.yml` | El trabajo (`workflow_call`). Está aparte para que la cola lo cubra entero |
| `.github/actions/preparar-ubuntu/action.yml` | Instala en el runner lo que necesita el proyecto (ver [Desarrollo](desarrollo.md)). Lo usan `trabajar` y `comprobar` |
| `.github/claude/*.sh` | Los pasos con lógica, que así se pueden probar en local |
| `.github/claude/instalar-skills.sh` | Instala los [skills](#skills) |
| `.github/claude/progreso.py` | El [comentario de progreso](#aplicar-un-plan-desde-un-issue): lee los checks de los ficheros del plan y los copia al issue (ADR-07 de [ADR.md](ADR.md)). Sus órdenes son `empezar`, que crea el comentario; `vigilar`, que queda en segundo plano mientras Claude trabaja; y `acabar`. Sus tests, en `.github/claude/test_progreso.py` (`python3 -m unittest discover -s .github/claude`) |
| `.github/ISSUE_TEMPLATE/claude.yml` | El formulario del issue. Sus etiquetas `Rama` y `Prompt` y su orden no se cambian, porque el workflow busca esos títulos. No lleva `labels:`, porque GitHub pondría la etiqueta también al issue de un desconocido |

| Job | Qué hace | Permisos del `GITHUB_TOKEN` | Token de Claude |
|-----|----------|-----------------------------|-----------------|
| `permiso` | Comprueba el permiso, lee la rama y el prompt, mira que la rama exista, deja el prompt como artefacto y, si algo falla, lo explica en el issue | `contents: read`, `issues: write` (para ese comentario) | No |
| `ejecutar` | Llama a `claude-ejecutar.yml`, con los cinco jobs siguientes | `contents: write`, `issues: write`, `pages: write`, `id-token: write` | Lo recibe y lo pasa |
| `trabajar` | Prepara Ubuntu, instala los skills, lanza Claude, lleva el comentario de progreso y guarda como artefactos sus commits y el gasto | `contents: read`, `issues: write` (para el progreso) | Sí, solo en el paso que lanza a Claude |
| `subir` | Sube los commits a la rama | `contents: write` | No |
| `comprobar` | Compila, prueba, arranca y pasa los e2e a lo que ha quedado en la rama, y deja el resumen, los logs y el artefacto `e2e` | `contents: read` | No |
| `pages` | Publica en GitHub Pages la portada, el informe y los vídeos (environment `github-pages`) | `pages: write`, `id-token: write` | No |
| `gasto` | Escribe el gasto y el resultado en el resumen y, si hay issue, lo comenta | `issues: write` | No |

`pages` y `gasto` bajan los scripts sin `contents: read` porque el repositorio es público; si dejara de serlo, lo necesitarían.

## Reglas de seguridad

El repositorio es público. Se impide que alguien sin escritura ponga a Claude a trabajar; quienes la tienen son de confianza. Todo cambio en estos workflows las respeta:

1. Solo se ejecuta si el permiso es `write` o `admin`: el de quien lanza a mano o, desde un issue, el de quien pone la etiqueta y el del autor; y además el de quien relanza. Se comprueba antes de leer la petición (`.github/claude/comprobar-permiso.sh`). Cualquier otro valor, o un error al consultarlo, es un no. El job que lanza a Claude solo corre si `permiso` acaba bien.
2. El prompt, la rama y cualquier texto que venga de fuera **nunca** van en un `${{ }}` dentro de un `run:`. Se leen con `jq` de `$GITHUB_EVENT_PATH` o se pasan por `env:`, y siempre entre comillas.
3. A Claude no se le da el `GITHUB_TOKEN`: el checkout de la rama de trabajo en `trabajar` lleva `persist-credentials: false`, y en ese job el token solo está en el `env:` de los dos pasos del progreso, nunca en el del paso de Claude ni en `$GITHUB_ENV`. No está aislado de él, porque comparten máquina y usuario; se acepta porque ese token solo puede leer el repositorio y escribir en issues, y el prompt es siempre de alguien con escritura.
4. El token de Claude solo está en el `env:` del paso que lo lanza.
5. El log, los artefactos y los comentarios de los issues de un repositorio público son públicos, y la web de Pages también: no se vuelca en ellos la conversación de Claude y no se usa `--verbose`. `progreso.py` no escribe el prompt en el log, solo lee ficheros que, resueltos los enlaces simbólicos, están dentro de la rama de trabajo, y evita que una `@` de una tarea avise a alguien.
6. `permissions: {}` en cada workflow, y en cada job solo lo que necesita. El job que llama a otro workflow concede la suma de lo que piden los de dentro.
7. Las actions, de GitHub o de terceros, se fijan por el SHA completo de su commit, con la versión en un comentario. La excepción son `agent-kit`, que es del dueño y del que se quiere siempre lo último, y el paquete `playwright-cli` que instala.
8. Los `.sh`, `progreso.py` y las actions del proyecto se cogen de la rama por defecto, no de la de trabajo, que puede no tenerlos o haberlos cambiado. Por eso los checkouts van a carpetas distintas: `ci/` (rama por defecto) y, en los jobs que tocan la rama de trabajo, `proyecto/`.
9. Desde un issue, el prompt es el texto que trae el evento de la etiqueta, no el actual, y a Claude no se le pasan los comentarios. El comentario de un rechazo no repite nada del issue.
