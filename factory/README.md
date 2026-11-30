# Factory: bucle de Ralph

Lleva cada issue del repositorio por sus fases, una vuelta tras otra. En cada vuelta, `do-factory-siguiente-fase` decide en el host en qué fase está el issue y, si es una fase de la lista, su skill hace una unidad de trabajo dentro del sandbox del issue (`sbx`).

## Qué hay aquí

| Fichero | Para qué |
| --- | --- |
| `contrato.md` | Lo que comparten los skills de fase: qué leen al empezar, cómo trabajan y qué hacen al terminar |
| `formatos.md` | Los formatos fijos: carpeta del issue, planes, `progreso.md`, `cambios-plan.md`, `dudas.md`, `notas.md`, commit, informe de vuelta, comentarios de Humano, respuestas desde GitHub y telemetría |
| `verificar.sh <rama> <log>` | Red de seguridad: todas las pruebas de `factory.verificar` sobre una rama local, en un sandbox nuevo (un clon limpio) |
| `cerrar.sh N [--verificar \| --descartar]` | Cierra un issue revisado: trae la rama de desarrollo, hace el `git merge --squash` (con la copia de la telemetría), pasa la red de seguridad **antes del push**, sube, cierra el issue con las tablas de telemetría y borra su rama y su worktree. Sale con 3 si hay conflicto y con 4 si falla la red de seguridad. Con `--descartar`, lo cierra sin fusionar («not planned») y conserva la rama remota. Lo lanzan `/do-factory-cerrar` y `/do-factory-dudas` |
| `telemetria.sh N [CARPETA]` | El bloque de telemetría del comentario «Cerrado»: tablas por sesión y por fase, con totales (ver [Telemetría](#telemetría)) |
| `planes-desfasados.sh <carpeta>` | Qué planes de un issue están desfasados respecto a su source (`revisado-contra`) |
| `tablero.sh` | Crea, comprueba y mueve tarjetas del tablero (ver [Tablero](#tablero)) |
| `sandbox/` | La plantilla del sandbox (`Dockerfile` y `construir.sh`) |

Lo que hablan con GitHub y con sbx lo hacen a través de las herramientas de [`util/`](#herramientas-de-util), y lo que comparten entre ellos está en [`lib/`](#funciones-comunes-de-lib). Todos tienen la misma forma: ver [Cómo están escritos los scripts](#cómo-están-escritos-los-scripts).

Los skills están en `.claude/skills/do-factory-*`: `siguiente-fase` (decide la fase), `decidir` (resuelve dudas sin preguntar), uno por fase (`fase-planeando`, `fase-implementando`, `fase-creando-tests`, `fase-depurando`) y `fusionar` (resuelve los conflictos de traer la rama de desarrollo, o los deja para la persona). La persona lanza, en la fase Humano: `dudas` (responder lo que la fábrica no puede decidir), `conflictos` (resolver los conflictos que la fábrica no ha sabido resolver) y `cerrar` (fusionar y cerrar un issue que la fábrica da por terminado, después de revisarlo). Los tres los lanza también el bucle con `--respuestas`, cuando la persona ha respondido desde GitHub (ver [Humano: responder desde GitHub](#humano-responder-desde-github)).

## Puesta en marcha

Lo que hay que hacer una vez para que la fábrica pueda trabajar en un proyecto, en este orden. Las órdenes se lanzan desde la raíz del repositorio.

### 1. La máquina

- Linux con KVM: `lsmod | grep kvm` tiene que sacar `kvm_intel` o `kvm_amd`, y el usuario tiene que estar en el grupo `kvm` (`sudo usermod -aG kvm $USER` y volver a iniciar sesión). Si la máquina es virtual, necesita virtualización anidada.
- Instalados: `git`, `gh`, `jq`, `node`, `claude`, `flock`, Docker Engine y `sbx`. Docker Engine y `sbx` se instalan juntos con `curl -fsSL https://get.docker.com | sudo SBX=1 sh`.
- `sbx diagnose` tiene que pasar todo.

### 2. Sesiones en el host

- **Docker**: `sbx login`.
- **GitHub**: `gh auth login`, con los permisos `repo`, `project` y `workflow` (`gh auth refresh -s project` si falta `project`). Esta sesión es la que usa el script del host para mover tarjetas, fusionar y cerrar issues.

### 3. El repositorio

- `agents.config.js` con las claves de `factory` (ver más abajo), salvo `tablero`, que la escribe el paso 4.
- Los skills `do-factory-*` en `.claude/skills/`, con commit.
- La rama de desarrollo creada y subida: `git branch developer master && git push -u origin developer` (con el nombre de `factory.rama`).
- La carpeta principal, siempre en esa rama (`git switch developer`). Cada issue se trabaja en su worktree, `../<repositorio>-wt-issue-N`, que crea el bucle. El sandbox solo ve lo que tiene commit.

### 4. El tablero

```bash
factory/tablero.sh
```

Crea el tablero, lo enlaza al repositorio y escribe `factory.tablero` en `agents.config.js`. Después hay que hacer commit de `agents.config.js`. Ver [Tablero](#tablero).

### 5. La plantilla del sandbox

```bash
factory/sandbox/construir.sh
sbx template ls        # tiene que salir la de factory.plantilla
```

### 6. El login de Claude para los sandboxes

Una sola vez por máquina. Se hace en un sandbox de usar y tirar sobre una carpeta vacía, no sobre el repositorio, porque sin `--clone` sbx monta la carpeta con escritura:

```bash
mkdir -p /tmp/sbx-login && cd /tmp/sbx-login
sbx run claude --name login -t <factory.plantilla> --pull never --rm
```

Dentro, `/login` en Claude y salir. El token queda en el host (`sbx secret ls` muestra `anthropic` con `oauth configured`) y vale para todos los sandboxes. Un `sbx reset` lo borra.

### 7. El token de GitHub para los sandboxes

El agente del sandbox lleva un token propio, limitado a este repositorio: con él sube la rama del issue (`git push origin issue-N`) y comenta en el issue. No necesita permiso de Projects: dentro del sandbox nada toca el tablero. GitHub no tiene API para crear tokens: se hace en la web.

1. https://github.com/settings/personal-access-tokens → **Generate new token**.
2. Nombre (por ejemplo `factory-sandbox`) y caducidad.
3. **Repository access** → *Only select repositories* → el repositorio del proyecto.
4. **Repository permissions**: **Contents** → *Read and write* (el push de la rama del issue); **Issues** → *Read and write* (los comentarios). *Metadata* se pone solo.
5. Generarlo, copiarlo y guardarlo en sbx, que lo pide sin mostrarlo:
   ```bash
   sbx secret set github
   ```

`sbx secret ls` tiene que mostrar `github` con `(stored)`. El token no entra en el sandbox: el proxy de sbx lo añade a cada petición. Para cambiar sus permisos no hace falta crear otro: se edita en la misma página y el valor no cambia. Cuando caduque, se repiten estos pasos.

### 8. Comprobar que todo funciona

```bash
factory/tablero.sh --comprobar
sbx --no-input create --clone --name prueba -t <factory.plantilla> --pull never claude .
sbx exec prueba gh issue view 1 --json title          # lee issues con el token
sbx exec prueba claude -p "Responde OK" --model haiku  # Claude tiene sesión
sbx rm --force prueba
```

### 9. Los issues

Cada issue lleva en su cuerpo una sección `## Planes` con los planes que necesita, en orden (por ejemplo `spec.md` y `tareas.md`). La persona pone **Agent-ready** en **Yes** en el tablero cuando el issue está listo para que lo coja la fábrica. La fábrica solo coge issues cuyo **autor tiene permiso de escritura** en el repositorio (`write` o `admin`): en un repositorio público cualquiera puede abrir un issue y editar su cuerpo después de que se apruebe. Para trabajar la idea de alguien de fuera, la persona abre un issue propio con ese contenido.

## Claves de `agents.config.js` que lee

Todas van dentro de `factory`:

- `plantilla`: nombre de la plantilla de sbx con la que se crea el sandbox de cada issue (`issue-1`, `issue-2`...). Se construye con `factory/sandbox/construir.sh`.
- `fases`: los nombres de las fases que tienen skill, que son también los de sus columnas en el tablero. Pendiente, Hecho, Humano y Respondido existen siempre y no van en la lista. El skill de cada fase se llama `do-factory-fase-<fase>`, con el nombre sin acentos, en minúsculas y con guiones (`Creando tests` → `do-factory-fase-creando-tests`), y se lanza con la carpeta del issue y el motivo de `do-factory-siguiente-fase` como argumentos.
- `rama`: rama de desarrollo. De ella salen las ramas de los issues (`issue-N`) y en ella se fusionan, con `git merge --squash`. No es la rama principal del repositorio.
- `tablero`: número del tablero Kanban. Lo escribe `factory/tablero.sh` al crearlo.
- `verificar`: todas las pruebas que tienen que pasar (unitarios, API y e2e cuando los haya), en un clon limpio y desde la raíz. Es la red de seguridad: se pasa antes de dejar un issue terminado en Humano y, al cerrarlo, antes del push. Por ejemplo `cd servidor && ./mvnw -q verify` y `cd cliente && npm ci && npm run build`.

El orden de `fases` no es un camino obligatorio: solo sirve para desempatar cuando hay varias fases sin terminar. Qué hace cada fase y cuándo está terminada lo dicen las secciones "Cuándo toca" y "Terminada cuando" del `SKILL.md` de su skill, que es lo que lee `do-factory-siguiente-fase`.

También lee `planes`: la carpeta de cada issue es `<planes>/<número>-<slug>/`.

La fábrica no toca la rama principal del repositorio (`master`): trabaja solo con `factory.rama`.

## Tablero

```bash
factory/tablero.sh                    # crea o completa el tablero
factory/tablero.sh --comprobar        # no crea nada: dice si está bien (lo usa factory.sh al arrancar)
factory/tablero.sh --columna N        # la columna del issue N ("" si no está en el tablero)
factory/tablero.sh --mover N COLUMNA  # pone el issue N en esa columna (lo añade si no está)
```

Crea el tablero en la cuenta dueña del repositorio, con el nombre del repositorio, lo enlaza a él y guarda su número en `factory.tablero`. Es idempotente: hay que relanzarlo cuando cambian las fases.

- **Columnas**: las opciones del campo `Status` de serie del proyecto, que son Pendiente, una por fase, Hecho, Humano y Respondido. Las tarjetas las mueve la fábrica, salvo de Humano a **Respondido**, que lo hace la persona cuando ha respondido en el issue. `--comprobar` exige todas. Al cambiar las opciones se borran las de serie (Todo, In Progress, Done), y GitHub desactiva las automatizaciones que las usaban. No es un campo `Fase` propio porque la API de GitHub solo crea vistas de tablero agrupadas por `Status`, y `Status` no se puede renombrar.
- **Opciones que sobran** (una fase quitada de la configuración): se borran solo si ninguna tarjeta las usa; si no, se quedan al final. Las que siguen conservan su id, así que las tarjetas no pierden la columna.
- **Agent-ready**: campo de selección única con Yes y No. Lo cambia solo la persona.
- **Vista `Kanban`**: de tablero, agrupada por `Status`. La vista de tabla "View 1" que trae todo proyecto se deja; para borrarla está la función `borrar_vista_por_defecto` del script, que no llama nadie.

## Humano: responder desde GitHub

Cuando la fábrica necesita a la persona (dudas, tope de vueltas, un issue terminado o un conflicto), pasa el issue a **Humano** con un comentario que la menciona. Ese comentario abre una **ronda**: lleva la marca `<!-- factory:humano:<tipo>:N:<SHA> -->`, con el tipo de Humano y el SHA de HEAD de `issue-N` (formatos en `formatos.md`, «Los comentarios de Humano»).

La persona responde de una de dos formas:

- **Con Claude**, en el host: `/do-factory-dudas <carpeta>` en el worktree del issue, `/do-factory-cerrar N` en la carpeta principal o `/do-factory-conflictos N` en el worktree. Solo aceptan el issue con la tarjeta en Humano.
- **Desde GitHub**, en la web o el móvil, sin abrir Claude:
  1. Marca **una casilla por pregunta** en el comentario de la ronda: en las dudas, una de sus opciones; en el cierre, «Acepto cerrar» o «Que la fábrica siga».
  2. Si elige «Otra» (o «Que la fábrica siga»), escribe un comentario suyo con lo que quiere: en las dudas, una línea `D-nn: ...` por duda.
  3. **Mueve la tarjeta a Respondido.** Es la señal: mientras no la mueve, el bucle no mira el issue, así que nunca coge una respuesta a medias.

  Un conflicto no se puede responder desde GitHub: su comentario no lleva casillas y, si se mueve a Respondido, la fábrica contesta que hace falta Claude.

### La vuelta de respuesta

El bucle coge antes los issues de **Respondido** que los demás, con los mismos filtros (Agent-ready, autor con permiso de escritura, sin bloqueos). Con ellos hace una vuelta propia, que no cuenta para el tope de vueltas, no crea sandbox y no trae la rama de desarrollo:

1. **Recoge** las respuestas, en bash y sin interpretarlas (`recoger_respuestas`): coge el último comentario de ronda **del dueño del repositorio** y comprueba que es del issue, que su SHA es **exactamente** HEAD de `issue-N` (si alguien ha hecho commits después, la ronda ya no vale), que existe el skill `do-factory-<tipo>` y que todas las ediciones del comentario son de cuentas con `write` o `admin`. Lo escribe todo en `.factory/issue-N/respuestas.md`, con los comentarios posteriores a la ronda que son de cuentas con permiso y no son de la fábrica (los que empiezan por `<!-- factory -->` se descartan). Si algo no cuadra, el issue vuelve a Humano con un comentario que dice qué ha fallado.
2. **Aplica** las respuestas con `claude -p "/do-factory-<tipo> --respuestas <fichero>"`, en el worktree del issue y con el modelo por defecto. El skill deja el issue igual que en modo interactivo (los mismos ficheros, commit, push, tarjeta y comentario) y termina con la línea `HUMANO: Pendiente`, `HUMANO: Humano` o `HUMANO: Cerrado`, que el bucle apunta en el log. Si falta algo (una pregunta sin casilla o con dos, «Otra» sin su comentario), comenta solo lo que falta y deja el issue en Humano con la misma ronda: la persona corrige sus casillas y vuelve a mover la tarjeta.

Con «Acepto cerrar», `do-factory-cerrar` lanza `factory/cerrar.sh N`: si hay conflicto, abre una ronda de conflicto; si falla la red de seguridad, comenta la salida y devuelve el issue a Pendiente (irá a Depurando). Con «Cerrarlo sin fusionar» (una opción del tope de vueltas), `do-factory-dudas` lanza `factory/cerrar.sh N --descartar`.

Con `--dry-run`, la vuelta de respuesta recoge las respuestas y escribe el fichero, pero no lanza el skill ni toca GitHub. Al acabar borra el worktree del issue, como cualquier vuelta en `--dry-run`.

### Los permisos de la sesión

La sesión que aplica las respuestas corre **en el host, sin sandbox**, así que lleva una lista cerrada de permisos (`--permission-mode default --strict-mcp-config` y `--allowedTools`), atada al número del issue:

- `Read`, `Grep`, `Glob`, y editar ficheros solo en `agents_plans/` y `.factory/` del worktree: las reglas son `Edit(/agents_plans/**)` y `Edit(/.factory/**)`, que en Claude Code valen para todas las herramientas que editan ficheros, también `Write`.
- `git log`, `show`, `diff`, `status`, `rev-parse`, `add`, `commit` y `branch --show-current`; `git push` solo de `origin issue-N` (con o sin `-q`).
- `gh issue view N`, `gh issue comment N --body-file ...`, `gh repo view` y `gh api` de los comentarios del issue N.
- `factory/tablero.sh --columna N`, `--mover N Pendiente` y `--mover N Humano`; `factory/cerrar.sh N` y `factory/cerrar.sh N --descartar`.

Lo demás lo deniega Claude Code, no el bucle: con `--permission-mode default` y sin nadie delante, lo que no está en la lista no se ejecuta. Eso incluye las órdenes compuestas (`cd ... &&`), tuberías, heredocs o intérpretes. Por eso los skills lanzan las órdenes sueltas y tal cual, y escriben los ficheros con Edit o Write.

Al cerrar, `cerrar.sh` borra el worktree en el que corre la sesión: Claude Code da entonces `Exit code 1` por su propio `pwd`, aunque el script haya ido bien. Lo que vale es la última línea del script.

## Telemetría

Cada sesión de Claude que lanza el bucle, y cada red de seguridad, deja una línea en `.factory/issue-N/telemetria.jsonl`, en la carpeta principal: tokens, duración, turnos, coste estimado y modelo. Al cerrar, todo sale en el comentario «Cerrado» en dos tablas, por sesión y por fase. El formato de la línea y de las tablas está en `formatos.md`, «Telemetría».

- **Dónde se escribe.** En el host, al acabar cada sesión: `lanzar_claude` la lanza con `--output-format json`, separa stdout (`.json`) y stderr (`.err`), y saca el texto final al `.txt` de siempre, que es lo que leen los `grep` de `FASE:` y `HUMANO:`. Después `apuntar_sesion` escribe la línea, y solo entonces el bucle para si la sesión ha ido mal: así también quedan las sesiones que lo paran. La red de seguridad la apuntan `verificar_y_entregar` y `cerrar.sh` (`apuntar_red`, en `lib/comun.sh`).
- **Sin commits en `issue-N`.** Las rondas de Humano están atadas al `HEAD` de la rama y `siguiente-fase` interpreta cada commit: un commit de telemetría los rompería. El jsonl solo entra en git al cerrar, en el **mismo commit del squash**, como `agents_plans/N-slug/telemetria.jsonl` en la rama de desarrollo. `comprobar_fusion` no lo cuenta como diferencia entre la rama de desarrollo e `issue-N`. Tampoco hay telemetría en los comentarios durante las fases: solo en «Cerrado».
- **El número de vuelta** se calcula al empezar cada vuelta (1 + el mayor del jsonl). `cerrar.sh` lo recibe del bucle en la variable de entorno `FACTORY_VUELTA`, que el bucle pone al lanzar la sesión de respuesta y que hereda su Bash; con ella sabe también que su red de seguridad corre dentro de esa sesión (`dentro_de_sesion: true`), y las tablas no la suman dos veces. A mano no está, y calcula el número él.
- **Al cerrar desde el bucle**, `cerrar.sh` publica «Cerrado» con las tablas que hay hasta entonces y, al acabar la sesión de respuesta, el bucle apunta su línea y **edita** ese comentario (`completar_cerrado`) para que la incluya. Lo hace si el issue ha quedado cerrado, mire lo que mire la línea `HUMANO` (la sesión puede acabar mal después de cerrar, porque `cerrar.sh` le borra su carpeta). A mano, las tablas quedan sin la sesión de la persona.
- **Nunca para nada.** Si no se puede escribir una línea, leer el jsonl, copiarlo, generar las tablas o editar el comentario, el bucle lo apunta en el log y `cerrar.sh` saca un `AVISO:` por stderr, y los dos siguen. Las líneas rotas del jsonl se saltan.
- **`.factory/issue-N/` no se borra** al cerrar: si se reabre el issue, la numeración sigue y el segundo cierre sustituye la copia de la rama de desarrollo.

Los ficheros de cada sesión quedan en `~/.local/state/factory/sesiones/`: `<ts>-<N>-<sesión>.json` (todo lo que devuelve claude, por si mañana hace falta otro campo), `.err` y `.txt` (el texto final).

## Plantilla

```bash
factory/sandbox/construir.sh
```

Hay que repetirlo cada vez que cambie `factory/sandbox/Dockerfile` y, de vez en cuando, para tener el Claude Code del día. Construye siempre sin caché y con la imagen base descargada otra vez, y el Dockerfile hace `claude update`: cada construcción trae la **última versión de Claude Code** y lo dice al terminar. La que trae la base puede ser de hace meses, y un Claude Code viejo no conoce los modelos nuevos y elige otros por defecto (con la 2.1.162, `sonnet-4-6` u `opus-4-8`). Las microVM que ya existen siguen con la versión con la que se crearon: la nueva vale para las que se creen después.

## Herramientas de `util/`

Acciones de bajo nivel que no saben nada de la fábrica (ni fases, ni Humano, ni `agents.config.js`), para poder llevarlas a otros proyectos. Están en inglés y se usan como `docker`: `factory/util/<herramienta>.sh <entidad> <acción> [argumentos]`. Sin acción, cada una lista sus entidades; con solo la entidad, sus acciones.

| Herramienta | Entidades | Para qué |
| --- | --- | --- |
| `factory/util/github.sh` | `repo`, `issue`, `comment`, `label`, `user` | Los issues del repositorio de la carpeta actual (o de `GH_REPO`) |
| `factory/util/kanban.sh` | `board`, `field`, `view`, `item` | Un tablero de GitHub Projects, de usuario u organización (`KANBAN_OWNER` y `KANBAN_NUMBER`). Una columna es el valor del campo `Status`: `item set REPO N Status Planeando` |
| `factory/util/sandbox.sh` | `template`, `sandbox`, `repo` | Sandboxes de sbx con un clon del repositorio: crear, ejecutar con límite de tiempo **dentro** del sandbox, traer una rama del host y subirla |

Todas siguen las mismas reglas: los datos van a stdout y los errores a stderr; las preguntas (`exists`, `is-clean`, `can-write`...) salen con 0 (sí) o 1 (no); 2 es un error de uso y cualquier otro valor, un fallo. Crear y borrar son idempotentes.

## Funciones comunes de `lib/`

`lib/comun.sh` tiene lo que comparten los scripts de la fábrica y que, a diferencia de `util/`, sí sabe de la fábrica: ir a la carpeta principal (aunque se lance desde un worktree), leer `agents.config.js`, la ruta del worktree de un issue, el push sin las líneas `remote:`, los envoltorios de las herramientas de `util/`, las tarjetas del tablero, la carpeta de planes de un issue (`carpeta_issue`, `slug`) y lo que comparten el bucle y `cerrar.sh` para la telemetría (`siguiente_vuelta`, `anadir_linea`, `apuntar_red`). Se carga con `source` y al cargarse no hace nada: solo define funciones.

Para decidir dónde va una función: si te la llevarías a otro proyecto, va a `util/` como herramienta ejecutable; si sabe de la fábrica y la usan dos scripts o más, va a `lib/`; si solo la usa un script, se queda en él.

## Cómo están escritos los scripts

Todos tienen las mismas partes, en este orden:

1. **Cabecera**: qué hace y por qué está diseñado así, y los códigos de salida. El uso no: está solo en la ayuda, para que no haya dos copias que se desincronicen.
2. `set -euo pipefail` y `shopt -s inherit_errexit`, y el `source` de `lib/comun.sh`.
3. **Constantes**, con `readonly`, y un comentario con las **globales** que usa el script.
4. **`main`**: el algoritmo, legible de un vistazo.
5. **Las acciones** o pasos, en el orden en que los llama `main`. En las herramientas de `util/`, una función por entidad con un `case` de sus acciones.
6. **Bajo nivel**: lo que solo usa ese script.
7. **Ayuda**: solo textos.
8. `main "$@"; exit` en la última línea, todo en una: bash lee el script mientras lo ejecuta, y así se puede editar con el bucle en marcha.

Reglas:

- Globales en MAYÚSCULAS si no cambian después de cargarlas (se marcan `readonly`); en minúsculas, el estado que cambia.
- `local x; x="$(orden)"`, nunca `local x="$(orden)"`: con `local` delante se pierde el fallo de la orden.
- Una función que se llama dentro de `if`, `!`, `&&` o `||` corre sin `set -e`: tiene que comprobar ella cada orden.
- `falla` (o `die` en `util/`) dentro de `"$(...)"` solo sale del subshell, no del script.
- Códigos de salida: 0 bien, 1 falla (o "no" en las preguntas), 2 uso incorrecto. En las herramientas de `util/`, cualquier otro valor es un error (`die` sale con 3). Un script de la fábrica puede tener códigos propios a partir de 3 cuando quien lo llama necesita distinguir fallos (`cerrar.sh`: 3 conflicto, 4 red de seguridad).
- Pasarlos por [shellcheck](https://www.shellcheck.net/) antes de subir: `shellcheck factory/*.sh factory/*/*.sh` tiene que salir sin nada. La configuración está en `factory/.shellcheckrc`; un aviso que no aplica se silencia en su función con `# shellcheck disable=SCxxxx` y el porqué.
