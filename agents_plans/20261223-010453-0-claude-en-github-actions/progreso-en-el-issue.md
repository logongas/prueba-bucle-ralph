---
description: Si el prompt de un issue pide /do-plan-aplicar con un plan, la Action comenta en el issue sus tareas con barras de progreso y las va marcando mientras Claude trabaja; además instala los skills de agent-kit.
sources:
  - resource: tareas.md
---

# Progreso del plan en el issue

Cuando un issue pide aplicar un plan con `/do-plan-aplicar`, la Action pone en el issue un comentario con todas las tareas del plan y sus barras de progreso, y lo actualiza a medida que Claude las termina.

## Intención

La Action de [tareas.md](tareas.md) no dice nada en el issue desde que se pone la etiqueta `claude` hasta que acaba. Aplicar un plan puede llevar mucho rato, y para saber cómo va hay que entrar en la pestaña Actions, donde solo se ve girar el paso de Claude, porque su conversación no se vuelca al log.

Se quiere ver el progreso en el propio issue: qué tareas hay, cuáles están hechas, cuál ha fallado y por dónde va. Es lo mismo que enseña `agent-progress` en el ordenador del dueño.

Para eso hace falta además que `/do-plan-aplicar` funcione en la Action. Hoy no puede, porque los skills están solo en el ordenador del dueño.

## Contexto

### Requisitos antes de aplicarlo

- **[tareas.md](tareas.md) tiene que estar aplicado entero.** Al escribir este plan se estaba aplicando en otra sesión (fase 2), y los dos cambian los mismos ficheros. Las fases 3 a 6 habrán añadido jobs a `claude-ejecutar.yml` (`comprobar`, `pages`, `gasto`): leer los ficheros como estén entonces, no como se describen aquí.
- **`agent-kit` tiene que estar subido.** Al escribir este plan había cambios sin subir en `do-plan`, `do-plan-aplicar` y otros skills. La Action usa lo que haya en su `master` de GitHub.

### Lo que hay

- `.github/claude/ejecutar-claude.sh` lanza `claude -p --model sonnet --dangerously-skip-permissions --output-format json`, con el prompt por la entrada estándar y unas instrucciones fijas en `--append-system-prompt`.
- Lo llama el paso «Lanzar Claude» del job `trabajar` de `.github/workflows/claude-ejecutar.yml`. Antes, otros pasos bajan el prompt a `${{ runner.temp }}/peticion/prompt.txt`, los scripts a `ci/` (rama por defecto) y la rama de trabajo a `proyecto/`, y preparan Ubuntu (con Node 24).
- El workflow recibe `numero-issue`, vacío si se ha lanzado a mano. Al escribir este plan `trabajar` solo tiene `contents: read`, y el job `ejecutar` de `claude.yml`, `contents: write`.

### Los checks de un plan

- `/do-plan-aplicar` marca cada tarea en el fichero del plan en cuanto la termina: `- [ ]` pendiente, `- [✅]` hecha (también `- [x]`, de planes antiguos) y `- [❌]` fallida. Si una falla, se para. Por eso basta con mirar los ficheros: Claude no tiene que hacer nada más.
- Los checks están en el plan (`X.md`) o en sus fases (`X-001.md`, `X-002.md`...), en la misma carpeta. La línea del check es una sola frase; la explicación va debajo, sangrada y sin check.

### `agent-kit`

- Es público: `https://github.com/logongas/agent-kit`, rama `master`. Los skills están en `skills/global/<nombre>/`, y en el ordenador del dueño son enlaces desde `~/.claude/skills/<nombre>`. `do-plan-aplicar` usa `$HOME/.claude/skills/do-plan/planes.py`.
- `skills/global/playwright-cli.instalar.py` instala el comando `playwright-cli` con `npm install -g @playwright/cli@latest`, si no está. Lo necesitan los skills de tests e2e.
- Su ADR-24 de agent-sandbox cuenta un problema medido: con `claude -p` y subagentes en segundo plano, el principal espera de más con `sleep` o acaba con los subagentes a medias. Lo resuelve `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`.

### El formato

El [issue 87](https://github.com/logongas/prueba-bucle-ralph/issues/87) prueba que las barras hechas con emojis se ven bien en GitHub: 20 cuadros, con 🟩 o 🟨 para lo hecho y ⬜ para lo que falta.

## Diseño

### Cuándo hay progreso

Solo si se cumple todo:

1. La ejecución viene de un issue.
2. El prompt contiene `/do-plan-aplicar` y, después, la ruta de un `.md`. Si hay varias, vale la primera.
3. Ese fichero existe en la rama de trabajo, dentro de `proyecto/`. No valen rutas que salgan de esa carpeta, tampoco a través de un enlace simbólico: el comentario es público.
4. El plan, o sus fases, tiene algún check.

Si no, no se comenta nada y Claude se lanza igual, como con cualquier otro prompt. No es un error.

### El comentario

Uno solo por ejecución, con todas las tareas. Al relanzar el issue se crea otro nuevo.

```markdown
### Claude en GitHub Actions
🟨🟨🟨🟨🟨🟨🟨🟨🟨🟨🟨🟨⬜⬜⬜⬜⬜⬜⬜⬜ 3/5 60%
**Ahora:** Lanzar Claude desde el issue

**Fase 1 · Lanzarla a mano**
🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩 2/2 100%
- [✅] Crear el workflow
- [✅] Actualizar la wiki

**Fase 2 · Lanzarla desde un issue**
🟨🟨🟨🟨🟨🟨⬜⬜⬜⬜⬜⬜⬜⬜⬜⬜⬜⬜⬜⬜ 1/3 33%
- [✅] Crear el formulario
- [ ] Lanzar Claude desde el issue
- [ ] Actualizar la wiki

[Ver la ejecución](https://github.com/...)
```

- **Barra**: 20 cuadros. Lo hecho va en 🟩 si está todo, en 🟥 si hay alguna tarea fallida y en 🟨 en los demás casos. Los cuadros y el porcentaje se redondean hacia abajo. Con una tarea fallida se ve siempre al menos un 🟥, aunque no haya nada hecho.
- **Título de cada fase**: el primer `# ` de su fichero. Un plan sin fases lleva solo la barra general y sus tareas.
- **La línea de estado** es una de estas:

| Situación | Línea |
|---|---|
| Hay una tarea en ❌ | `**Parado en:** <tarea>` |
| Está todo hecho | `**Todo terminado**` |
| Claude trabaja y quedan tareas | `**Ahora:** <primera pendiente>` |
| Claude ha acabado y quedan tareas, sin ninguna en ❌ | `**Claude ha terminado con tareas pendientes**` |

- Los checks se escriben como en el plan; un `[x]` antiguo sale como `[✅]`.
- El texto de la tarea no se recorta. Los enlaces relativos se cambian por su texto, porque en el issue no llevan a ningún sitio, y se evita que una `@` avise a alguien (con un espacio de ancho cero detrás).

### Cómo se actualiza

Un script, `.github/claude/progreso.py`, con tres órdenes. Las usan dos pasos del job `trabajar`, uno antes y otro después de «Lanzar Claude»:

```
paso «Empezar el progreso»   progreso.py empezar   crea el comentario y guarda su id
                             progreso.py vigilar   queda en segundo plano: cada 10 s mira los ficheros
paso «Lanzar Claude»         (sin token de GitHub)
paso «Acabar el progreso»    progreso.py acabar    para al vigilante y hace la última pasada
```

- El vigilante solo edita el comentario si su texto ha cambiado.
- Un proceso lanzado en segundo plano en un paso sigue vivo en los siguientes, hasta que acaba el job.
- «Acabar el progreso» se ejecuta también si Claude falla o se cancela la ejecución.
- **El progreso nunca estropea el trabajo**: si GitHub no deja crear o editar el comentario, se avisa en el log y todo sigue.

### Seguridad

Siguen valiendo las reglas de [tareas.md](tareas.md), con los cambios de «Discrepancias con los planes anteriores». En concreto:

- `GH_TOKEN` va solo en el `env:` de los dos pasos del progreso, nunca en el de Claude ni en `$GITHUB_ENV`.
- El prompt se lee de su fichero, nunca con `${{ }}` dentro de un `run:`, y no se escribe en el log.
- `progreso.py` y el script de los skills se ejecutan desde `ci/`.

## Tareas

- [✅] Crear el script que instala los skills de agent-kit
  `.github/claude/instalar-skills.sh`: clona `https://github.com/logongas/agent-kit.git` (rama `master`, `--depth 1`) en una carpeta de `$RUNNER_TEMP`, enlaza en `$HOME/.claude/skills/` cada carpeta de `skills/global/` que tenga `SKILL.md` y ejecuta `skills/global/playwright-cli.instalar.py`. Muestra el commit de agent-kit que se ha usado. Si algo falla, acaba con error y un mensaje claro. Sigue el estilo de los demás `.sh` de la carpeta (cabecera con el uso y las variables, `set -euo pipefail`).
  Está hecho cuando, ejecutado en local con `HOME` y `RUNNER_TEMP` apuntando a carpetas temporales, quedan enlazados `do-plan` y `do-plan-aplicar` y funciona `planes.py carpetas` desde ese `HOME`; y cuando con una URL que no existe acaba con error. No tocar el `~/.claude` real ni instalar nada global en el ordenador del dueño: para probarlo, dar a npm un prefijo temporal (`NPM_CONFIG_PREFIX`) y quitar del `PATH` el `playwright-cli` que ya haya.
- [✅] Lanzar Claude sin segundo plano y con las instrucciones de los planes
  En `.github/claude/ejecutar-claude.sh`, lanzar `claude` con `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1`, con un comentario que diga por qué. Añadir a sus instrucciones que, si aplica un plan con `/do-plan-aplicar`: no abra `agent-progress` ni lo pregunte; si el plan ya está aplicado (tiene su `.aplicado.json` definitivo), pare sin hacer nada y lo diga; y marque cada tarea en el fichero del plan en cuanto la termine, antes de empezar la siguiente, porque el progreso del issue se saca de ahí.
  Está hecho cuando `bash -n` no da errores y, con un `claude` falso en el `PATH` que guarde sus argumentos y su entorno, se ve que recibe la variable y las instrucciones.
- [✅] Generar el texto del progreso a partir de los ficheros del plan
  En `.github/claude/progreso.py` (Python 3, sin dependencias), la parte que no habla con GitHub: sacar del prompt la ruta del plan según «Cuándo hay progreso», leer los checks del plan y de sus fases en orden, y generar el texto de «El comentario». No cuentan los checks que estén dentro de un bloque de código. Con sus tests en `.github/claude/test_progreso.py` (`unittest`).
  Está hecho cuando pasan los tests, que cubren: plan con fases y sin ellas; las cuatro líneas de estado; los tres colores de la barra; `[x]` antiguo; checks en un bloque de código; enlaces y `@` en una tarea; y, sin progreso, un prompt sin `/do-plan-aplicar`, sin `.md`, con un fichero que no existe, con una ruta que sale de la carpeta (con `../`, absoluta y por enlace simbólico) y con un plan sin checks.
- [✅] Crear y actualizar el comentario del issue en paralelo
  En `progreso.py`, las órdenes `empezar`, `vigilar` y `acabar` de «Cómo se actualiza». Hablan con GitHub con `gh api`, pasando el texto por la entrada estándar. `empezar` crea el comentario y guarda su id en un fichero de `$RUNNER_TEMP`; si no hay progreso que enseñar, no lo crea, y entonces `vigilar` y `acabar` no hacen nada. `acabar` espera a que el vigilante haya parado antes de su última edición, para que una edición atrasada no la pise. Un error de GitHub, o un fichero del plan que en ese momento no se puede leer, se avisa en el log y se reintenta en la vuelta siguiente; el script acaba bien.
  Está hecho cuando los tests, con un `gh` falso en el `PATH`, comprueban: que se crea un solo comentario; que solo se edita si hay cambios; que `acabar` deja el estado final y no queda ningún proceso vivo; y que si `gh` falla siempre, las tres órdenes acaban bien.
- [✅] Añadir los skills y el progreso al workflow
  En el job `trabajar` de `claude-ejecutar.yml`: un paso que ejecuta `instalar-skills.sh`, después de preparar Ubuntu y antes de lanzar Claude; «Empezar el progreso», justo antes de «Lanzar Claude», que ejecuta `empezar` y deja `vigilar` en segundo plano con su salida en un fichero de `$RUNNER_TEMP`; y «Acabar el progreso», justo después, con `if: ${{ always() }}`, que ejecuta `acabar` y muestra esa salida. Los dos pasos del progreso solo corren si hay `numero-issue`, llevan `continue-on-error: true` y son los únicos del job con `GH_TOKEN`. Añadir `issues: write` a `trabajar` y, si no lo tiene ya, al job `ejecutar` de `claude.yml`. Corregir los comentarios de los dos ficheros que hablen de los permisos.
  Está hecho cuando `actionlint` no da errores nuevos y se ha comprobado leyendo el YAML que el paso «Lanzar Claude» no recibe ningún token de GitHub.
- [✅] Comprobar que todo funciona en GitHub
  Subir los ficheros y crear la rama `prueba-claude` como dice «Cómo se prueba». En esa rama, poner un plan de prueba con dos fases de dos tareas muy pequeñas cada una (por ejemplo, crear un fichero de texto con una línea). Comprobar, con issues del dueño y la etiqueta `claude`:
  (1) con `/do-plan-aplicar <ruta del plan>`: el comentario aparece antes de que Claude empiece, se ve al menos un estado intermedio (consultarlo con `gh api` durante la ejecución), acaba en «Todo terminado» y los checks de la rama coinciden con los del comentario;
  (2) con un plan que tiene una tarea imposible: acaba en «Parado en», con su ❌ y la barra en rojo;
  (3) con un prompt normal y con una ruta que no existe: no hay comentario de progreso y Claude se ejecuta;
  (4) relanzar el primero sin tocar la rama: Claude para sin hacer nada, porque el plan ya está aplicado, y el comentario es nuevo;
  (5) a mano, con un prompt normal: funciona y no comenta nada.
  Si en (1) Claude no reconoce `/do-plan-aplicar` al llegarle por la entrada estándar, corregirlo en `ejecutar-claude.sh`. Al acabar, borrar la rama y cerrar los issues de prueba.
- [✅] Actualizar la wiki
  Lo que dice «Documentación», leyendo antes `agents_wiki/wiki-update.md`.

### Cómo se prueba

Un workflow solo se comprueba ejecutándolo en GitHub. El dueño autoriza a quien aplique este plan a lo mismo que en [tareas.md](tareas.md):

- subir los ficheros de este plan a `developer` y a `master`, dejándolas iguales. Antes, `git fetch`, y nunca `--force`;
- crear desde `developer` la rama `prueba-claude`, lanzar la Action sobre ella y crear issues de prueba;
- al acabar, borrar esa rama y cerrar esos issues.

Los planes de prueba son mínimos, porque gastan de la suscripción.

## Decisiones

- **El progreso lo escribe un script en paralelo, no Claude.** `/do-plan-aplicar` ya marca los checks en los ficheros, así que copiarlos no gasta tokens ni depende de que Claude se acuerde. **Candidata a ADR** (`agents_wiki/comun/ADR.md`).
- **El plan se reconoce por el prompt**: `/do-plan-aplicar` y la ruta de un `.md`. Si falta la ruta o el fichero no existe, es como si no se fuera a aplicar un plan: no hay progreso y Claude se lanza igual.
- **Un solo comentario con todas las fases**, con el formato de `agent-progress` y las barras del issue 87.
- **Un comentario nuevo por ejecución.**
- **Lanzado a mano, el progreso no se enseña en ningún sitio.**
- **El texto de las tareas no se recorta**: la línea del check ya es una sola frase.
- **Los skills se bajan siempre de `master` de `agent-kit`**, haya plan o no: sirven también para otros prompts. Si falla la descarga, falla la ejecución antes de gastar.
- **Se instala también `playwright-cli`**, para que funcionen los planes con tareas de e2e.
- **Claude no usa tareas en segundo plano**, como en agent-sandbox. A cambio, una orden de más de 10 minutos falla.
- **Un plan ya aplicado no se vuelve a aplicar.** Para repetirlo hay que borrar antes su `.aplicado.json` en la rama.
- **Se acepta el riesgo del token**: el del progreso solo puede leer el repositorio y escribir en issues, y no se le da a Claude, pero está en su misma máquina y con su mismo usuario, así que técnicamente podría llegar a él. El prompt siempre es de alguien con escritura.
- **`progreso.py` va en Python**, aunque los demás sean `.sh`: leer los checks y pintar las barras en bash es más difícil de hacer y de probar.

## Documentación

En `agents_wiki/comun/claude-en-github.md`:

- **Cómo se lanza**: cómo se aplica un plan desde un issue (el plan tiene que estar subido a la rama), qué enseña el comentario de progreso, cuándo no aparece y qué pasa con un plan ya aplicado.
- **Skills**: de dónde salen, que se usa lo que haya subido en `master` de `agent-kit` y que, sin ellos, la ejecución falla.
- **Cómo está hecho**: los ficheros nuevos y el permiso `issues: write` de `trabajar`.
- **Reglas de seguridad**: lo que cambia según «Discrepancias con los planes anteriores».

Revisar también su `description` y su línea en `agents_wiki/index.md`.

ADR nuevo en `agents_wiki/comun/ADR.md` (el número es el siguiente libre al aplicar):

> ## ADR-nn · El progreso de un plan lo copia al issue un script, no Claude
>
> **Contexto:** al aplicar un plan desde un issue se quiere ver en él qué tareas van hechas. Claude no recibe el `GITHUB_TOKEN`, y `/do-plan-aplicar` ya marca cada tarea en el fichero del plan.
>
> **Decisión:** `.github/claude/progreso.py` corre a la vez que Claude, lee los checks de los ficheros y los copia a un comentario del issue. El token lo reciben solo los pasos que lo lanzan. La regla se aplica en [claude-en-github.md](claude-en-github.md).
>
> **Alternativas descartadas:**
> - Pedir a Claude en el prompt que cree y edite el comentario: hay que darle el token, gasta de la suscripción y puede olvidarse de marcar una tarea.
>
> **Consecuencias:** el progreso depende del formato de los checks de `/do-plan-aplicar`: si cambia, hay que cambiar el script. El script y Claude comparten máquina y usuario, así que el token no está aislado de él; por eso solo puede leer el repositorio y escribir en issues.

## Dudas pendientes

Nada que tenga que decidir el dueño. Se comprueba al aplicar:

- Que `claude -p` ejecuta el skill cuando el prompt, con `/do-plan-aplicar`, le llega por la entrada estándar.
- Que `playwright-cli` encuentra navegador en la máquina de GitHub, que trae Google Chrome.

## Discrepancias con los planes anteriores

Todas con [tareas.md](tareas.md):

- **Permisos de `trabajar`**: allí solo tiene `contents: read`. Ahora tiene también `issues: write`.
- **Regla 4, a Claude no se le da el `GITHUB_TOKEN`**: se mantiene, pero ahora hay un token en la misma máquina, en otros pasos.
- **Regla 8, las actions se fijan por SHA**: `agent-kit` no se fija. Es del dueño, y se quiere siempre lo último.
- **Contexto, «el Claude de la Action no tiene los skills»**: ahora los tiene.

## Descartado

- **Que Claude cree y marque el comentario**: ver el ADR.
- **Un comentario por fase**: reparte el progreso en varios sitios.
- **Reutilizar el código de `agent-progress`**: solo se copia su formato de salida.
- **Parar si falta la ruta del plan o el fichero no existe**: el dueño prefiere que siga como un prompt normal.
- **Reutilizar el comentario al relanzar**: cada ejecución tiene el suyo.
- **Fijar `agent-kit` a un commit**: obliga a cambiarlo a mano con cada mejora de un skill.
- **Copiar los skills a este repositorio**: quedan duplicados y se desfasan.

## Fuera de alcance

- Enseñar el progreso al lanzar a mano.
- Enseñar el progreso de un prompt que no sea `/do-plan-aplicar` con la ruta de un `.md`: por ejemplo, con el nombre de la carpeta del plan o sin ruta.
- Cambiar los skills de `agent-kit` o `agent-progress`.
- Seguir un plan que se quedó a medias sin relanzar el issue.
