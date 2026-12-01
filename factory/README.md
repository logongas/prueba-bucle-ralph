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
| `tablero.sh` | Crea o comprueba lo que la fábrica necesita en GitHub: el tablero y la etiqueta (ver [Tablero](#tablero)) |
| `sandbox/` | La plantilla del sandbox (`Dockerfile` y `construir.sh`) |

Todo lo del issue (su estado, sus comentarios, las rondas de Humano, cerrarlo) pasa por [`lib/issue_manager.sh`](#el-issue-libissue_managersh), el tablero lo crea [`lib/kanban_manager.sh`](#lib-y-sus-capas) y los sandboxes de la fábrica los crea, con su red, [`lib/sandbox_manager.sh`](#los-sandboxes-de-la-fábrica), que también sirve para manejarlos a mano (listarlos, pararlos, borrarlos, darles la red de `factory.red`, reiniciar el daemon de sbx o comprobar todo lo que necesitan). Por debajo, lo que hablan con GitHub y con sbx lo hacen las herramientas de [`util/`](#herramientas-de-util). Todos tienen la misma forma: ver [Cómo están escritos los scripts](#cómo-están-escritos-los-scripts).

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
factory/lib/sandbox_manager.sh comprobar    # sbx, KVM, el daemon, los logins, la plantilla y la red
sbx --no-input create --clone --name prueba -t <factory.plantilla> --pull never claude .
sbx exec prueba gh issue view 1 --json title          # lee issues con el token
sbx exec prueba factory/lib/issue_manager.sh leer 1   # y la fábrica también (sin node ni configuración)
sbx exec prueba claude -p "Responde OK" --model haiku  # Claude tiene sesión
sbx rm --force prueba
```

### 9. Los issues

Los issues abiertos entran solos en el tablero, en **Backlog**, en la vuelta siguiente del bucle (o al momento, con las automatizaciones del paso 10). Cada issue lleva en su cuerpo una sección `Planes` con los planes que necesita (por ejemplo `spec.md` y `tareas.md`). Lo cómodo es abrirlo con la plantilla **Trabajo para la fábrica** (`.github/ISSUE_TEMPLATE/fabrica.yml`): pide la descripción y tiene una casilla por plan; cuentan los marcados (el formato, en `factory/formatos.md`, «Los planes»). La plantilla solo sale en GitHub si está en la rama por defecto. La persona **mueve la tarjeta a Pendiente** cuando el issue está listo para que lo coja la fábrica; si la devuelve a Backlog, la fábrica deja de cogerlo, y al volver a Pendiente sigue donde lo dejó (la fase sale de los planes y la rama). Un issue sin tarjeta, o con la tarjeta sin columna, está en Backlog: ante la duda, la fábrica no lo coge. Solo pueden mover tarjetas las cuentas con permiso de escritura en el proyecto (en un proyecto de usuario, el dueño y quien invite en *Settings → Manage access*; ser público no da permiso de escritura): invitar solo a quien también aprobaría issues. La fábrica solo coge issues cuyo **autor tiene permiso de escritura** en el repositorio (`write` o `admin`): en un repositorio público cualquiera puede abrir un issue y editar su cuerpo después de que se apruebe. Para trabajar la idea de alguien de fuera, la persona abre un issue propio con ese contenido.

El bucle se lanza con `factory/factory.sh` (sin fin; `--run-once`: una vuelta; `--dry-run`: sin tocar nada). Cuando no hay issues duerme 5 minutos, o los que diga `--sleep MIN`. Con `-i N` (`--issue-filter N`) solo coge el issue N, y con `-i LOGIN`, solo los issues de ese autor; el resto de requisitos no cambia.

### 10. Opcional: que los issues nuevos entren en Backlog al momento

Sin esto, un issue nuevo entra en el tablero en la vuelta siguiente del bucle (`sincronizar`); mientras tanto ya está en Backlog para la fábrica, aunque no se vea. Para verlo al momento, en la web del proyecto (*⋯ → Workflows*), activar dos automatizaciones de GitHub. La API no deja configurarlas: se hace a mano.

1. **Auto-add to project**: *Edit*, el repositorio y el filtro `is:issue is:open`, *Save and turn on*. Solo actúa con los issues que se crean o se modifican a partir de ese momento.
2. **Item added to project**: *Edit*, *When* «Item added to the project» solo con *Issues*, *Set* `Status` → `Backlog`, *Save and turn on*.

GitHub las desactiva solas si se borra la opción que usan (por ejemplo, al cambiar las columnas); la fábrica no depende de ellas.

## Claves de `agents.config.js` que lee

Todas van dentro de `factory`:

- `plantilla`: nombre de la plantilla de sbx con la que se crea el sandbox de cada issue (`issue-1`, `issue-2`...). Se construye con `factory/sandbox/construir.sh`.
- `fases`: los nombres de las fases que tienen skill, que son también los de sus columnas en el tablero. Backlog, Pendiente, Hecho, Humano y Respondido existen siempre y no van en la lista. El skill de cada fase se llama `do-factory-fase-<fase>`, con el nombre sin acentos, en minúsculas y con guiones (`Creando tests` → `do-factory-fase-creando-tests`), y se lanza con la carpeta del issue y el motivo de `do-factory-siguiente-fase` como argumentos.
- `rama`: rama de desarrollo. De ella salen las ramas de los issues (`issue-N`) y en ella se fusionan, con `git merge --squash`. No es la rama principal del repositorio.
- `red`: a dónde pueden conectarse los sandboxes de la fábrica, además de lo que ya deja sbx (la API de Claude, los registros de paquetes…). Es una lista de lo que acepta `sbx policy allow network`: `"ejemplo.com"`, `"*.ejemplo.com"`, `"ejemplo.com:443"`… `["**"]` es todo internet, para que el agente pueda leer lo que enlaza un issue o buscar documentación. Vacía o sin poner: solo lo que deja sbx, y un skill que necesite otra web acaba en Error (`403 Approval required`). Ver [La red de los sandboxes](#la-red-de-los-sandboxes).
- `tablero`: número del tablero Kanban. Lo escribe `factory/tablero.sh` al crearlo.
- `verificar`: todas las pruebas que tienen que pasar (unitarios, API y e2e cuando los haya), en un clon limpio y desde la raíz. Es la red de seguridad: se pasa antes de dejar un issue terminado en Humano y, al cerrarlo, antes del push. Por ejemplo `cd servidor && ./mvnw -q verify` y `cd cliente && npm ci && npm run build`.

El orden de `fases` no es un camino obligatorio: solo sirve para desempatar cuando hay varias fases sin terminar. Qué hace cada fase y cuándo está terminada lo dicen las secciones "Cuándo toca" y "Terminada cuando" del `SKILL.md` de su skill, que es lo que lee `do-factory-siguiente-fase`.

También lee `planes`: la carpeta de cada issue es `<planes>/<número>-<slug>/`.

La fábrica no toca la rama principal del repositorio (`master`): trabaja solo con `factory.rama`.

## Tablero

```bash
factory/tablero.sh                    # crea o completa el tablero y la etiqueta
factory/tablero.sh --comprobar        # no crea nada: dice si el tablero está bien (lo usa factory.sh al arrancar)
```

Es una fachada: el tablero lo hace `lib/kanban_manager.sh crear` (o `comprobar`), y la etiqueta, `lib/issue_manager.sh preparar`. Crea el tablero en la cuenta dueña del repositorio, con el nombre del repositorio, lo enlaza a él y guarda su número en `factory.tablero`. Es idempotente: hay que relanzarlo cuando cambian las fases. Para mover un issue o leer su estado está `lib/issue_manager.sh` (`mover N ESTADO`, `estado N`).

- **Columnas**: las opciones del campo `Status` de serie del proyecto, una por estado de la fábrica (`lista_estados`, en `lib/comun.sh`): Backlog, Pendiente, una por fase, Hecho, Humano y Respondido. Las tarjetas las mueve la fábrica, salvo de Backlog a **Pendiente** (la persona aprueba el issue) y de Humano a **Respondido** (la persona ha respondido en el issue). `--comprobar` exige todas. Al cambiar las opciones se borran las de serie (Todo, In Progress, Done), y GitHub desactiva las automatizaciones que las usaban. No es un campo `Fase` propio porque la API de GitHub solo crea vistas de tablero agrupadas por `Status`, y `Status` no se puede renombrar.
- **Opciones que sobran** (una fase quitada de la configuración): se borran solo si ninguna tarjeta las usa; si no, se quedan al final. Las que siguen conservan su id, así que las tarjetas no pierden la columna.
- **Vista `Kanban`**: de tablero, agrupada por `Status`. La vista de tabla "View 1" que trae todo proyecto se deja; para borrarla está la función `borrar_vista_por_defecto` de `lib/kanban_manager.sh`, que no llama nadie.
- **Etiqueta** `agente trabajando`: no es del tablero, es del repositorio, pero la crea también este script (y el bucle al arrancar). La pone y la quita el bucle.
- **La sincronización del proyecto con el issue status** de GitHub (en los ajustes del proyecto) se deja **apagada**: solo actúa si las columnas se llaman como los status, y las automatizaciones moverían tarjetas sin que la fábrica lo sepa.

## El issue status

GitHub enseña en la cabecera de cada issue su **issue status** (Backlog, Todo, In progress, In review, Done, Not planned, Duplicate). La fábrica lo pone como reflejo de su estado:

| Estado de la fábrica | Issue status |
| --- | --- |
| Backlog (o sin tarjeta) | Backlog |
| Pendiente | Todo |
| Una fase (Planeando, Implementando, Creando tests, Depurando) | In progress |
| Respondido | In progress |
| Humano (dudas, tope, conflicto o revisión final) | In review |
| Hecho, fusionado (`cerrar.sh N`) | Done (lo pone GitHub al cerrar) |
| Hecho, sin fusionar (`cerrar.sh N --descartar`) | Not planned (lo pone GitHub al cerrar) |

- Lo pone `issue_manager.sh mover` cada vez que cambia el estado. Lo que mueve la persona (de Backlog a Pendiente, de Humano a Respondido) lo nota `issue_manager.sh sincronizar`, que el bucle lanza **al principio de cada vuelta** y que pone Backlog a los de Backlog, Todo a los de Pendiente e In progress a los de Respondido. Solo escribe lo que ha cambiado.
- **El tablero manda.** El status es un reflejo: si no se puede poner (la función está en *preview*), `issue_manager.sh` avisa por stderr y sigue. Si una automatización de GitHub lo cambia (asignar a alguien pasa a Todo, enlazar un PR a In review), el siguiente `mover` lo vuelve a poner bien.
- A un issue cerrado no se le cambia: poner un status abierto lo reabriría.
- Se escribe con la mutación GraphQL `setIssueStatus`, con los ids de `planningStatuses` del repositorio (`util/github.sh issue set-status N STATUS`).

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

El bucle coge antes los issues de **Respondido** que los demás, con los mismos filtros (autor con permiso de escritura, sin bloqueos: los candidatos de `issue_manager.sh candidatos`). Con ellos hace una vuelta propia, que no cuenta para el tope de vueltas, no crea sandbox y no trae la rama de desarrollo:

1. **Recoge** las respuestas, en bash y sin interpretarlas (`recoger_respuestas`). `issue_manager.sh respuesta N` busca la última ronda de la fábrica y comprueba que es de este issue y que todas las ediciones de su comentario son de cuentas con `write` o `admin`; da su texto y los comentarios posteriores de cuentas con permiso que no son de la fábrica. El bucle comprueba lo suyo: que el SHA de la ronda es **exactamente** HEAD de `issue-N` (si alguien ha hecho commits después, la ronda ya no vale) y que existe el skill `do-factory-<tipo>`. Lo escribe todo en `.factory/issue-N/respuestas.md`. Si algo no cuadra, el issue vuelve a Humano con un comentario que dice qué ha fallado.
2. **Aplica** las respuestas con `claude -p "/do-factory-<tipo> --respuestas <fichero>"`, en el worktree del issue y con el modelo por defecto. El skill deja el issue igual que en modo interactivo (los mismos ficheros, commit, push, tarjeta y comentario) y termina con la línea `HUMANO: Pendiente`, `HUMANO: Humano` o `HUMANO: Cerrado`, que el bucle apunta en el log. Si falta algo (una pregunta sin casilla o con dos, «Otra» sin su comentario), comenta solo lo que falta y deja el issue en Humano con la misma ronda: la persona corrige sus casillas y vuelve a mover la tarjeta.

Con «Acepto cerrar», `do-factory-cerrar` lanza `factory/cerrar.sh N`: si hay conflicto, abre una ronda de conflicto; si falla la red de seguridad, comenta la salida y devuelve el issue a Pendiente (irá a Depurando). Con «Cerrarlo sin fusionar» (una opción del tope de vueltas), `do-factory-dudas` lanza `factory/cerrar.sh N --descartar`.

Con `--dry-run`, la vuelta de respuesta recoge las respuestas y escribe el fichero, pero no lanza el skill ni toca GitHub. Al acabar borra el worktree del issue, como cualquier vuelta en `--dry-run`.

### Los permisos de la sesión

La sesión que aplica las respuestas corre **en el host, sin sandbox**, así que lleva una lista cerrada de permisos (`--permission-mode default --strict-mcp-config` y `--allowedTools`), atada al número del issue:

- `Read`, `Grep`, `Glob`, y editar ficheros solo en `agents_plans/` y `.factory/` del worktree: las reglas son `Edit(/agents_plans/**)` y `Edit(/.factory/**)`, que en Claude Code valen para todas las herramientas que editan ficheros, también `Write`.
- `git log`, `show`, `diff`, `status`, `rev-parse`, `add`, `commit` y `branch --show-current`; `git push` solo de `origin issue-N` (con o sin `-q`).
- De `factory/lib/issue_manager.sh`: `leer N`, `comentarios N`, `persona`, `estado N`, `mover N Pendiente`, `mover N Humano`, `comentar N --fichero ...` y `abrir-ronda N conflictos ...`. Ningún `gh`.
- `factory/cerrar.sh N` y `factory/cerrar.sh N --descartar`.

Lo demás lo deniega Claude Code, no el bucle: con `--permission-mode default` y sin nadie delante, lo que no está en la lista no se ejecuta. Eso incluye las órdenes compuestas (`cd ... &&`), tuberías, redirecciones (`< fichero`), heredocs o intérpretes. Por eso los skills lanzan las órdenes sueltas y tal cual, escriben los ficheros con Edit o Write y pasan los textos a `issue_manager.sh` con `--fichero`.

`do-factory-siguiente-fase` también corre en el host con su propia lista (en `decidir_fase`): leer, buscar, `git log`/`show`/`diff`/`status`/`branch`/`add`/`commit`, editar en `agents_plans/`, `factory/planes-desfasados.sh` y, del issue, solo `issue_manager.sh leer N` y `comentarios N`.

Si un skill necesita una orden nueva de `issue_manager.sh`, hay que añadirla también a estas listas.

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

## Los sandboxes de la fábrica

sbx no tiene etiquetas. Un sandbox es de la fábrica si cumple las dos cosas: su nombre es de los que pone ella (`issue-N`, `verificar-…`, `cierre-…`) y se creó sobre la carpeta principal de este repositorio (`sandboxes_fabrica`, en `lib/comun.sh`). Un `issue-5` de otro proyecto no se toca nunca.

Lo que hace el bucle solo:

- **Al arrancar** (`limpiar_sandboxes`): conserva cada `issue-N` cuyo issue sigue en el bucle y no tiene cambios sin commit; antes sube su rama. Los demás los borra.
- **Al empezar cada vuelta** (`asegurar_daemon`): si sbx se ha actualizado, su daemon sigue con la versión vieja y todas las órdenes fallan hasta reiniciarlo. El bucle lo reinicia y lo apunta en el log. Esto para **todos** los sandboxes, también los que no son de la fábrica. Con `--dry-run` solo avisa.

`sandbox.sh` nunca le da la terminal a sbx como entrada. Si se la diera, después de una actualización sbx preguntaría en la terminal si reinicia el daemon, y el bucle se quedaría esperando sin que se viera la pregunta.

A mano, con el bucle parado:

```bash
factory/lib/sandbox_manager.sh              # los de la fábrica y su estado
factory/lib/sandbox_manager.sh stop [12…]   # pararlos (todos, o los que se digan)
factory/lib/sandbox_manager.sh rm [12…]     # borrarlos; antes sube la rama de cada issue-N (--force: aunque el bucle esté en marcha)
factory/lib/sandbox_manager.sh red [12…]    # darles ya la red de factory.red y ver la que tiene cada uno
factory/lib/sandbox_manager.sh daemon       # reiniciar el daemon de sbx si se ha actualizado
factory/lib/sandbox_manager.sh comprobar    # comprobar, sin cambiar nada, lo que necesitan; dice cómo arreglar lo que falle
```

### La red de los sandboxes

sbx corta todas las conexiones que no permite una regla. Además de sus reglas globales y las del agente, la fábrica da a cada sandbox suyo los hosts de `factory.red`, con reglas de sbx **solo para ese sandbox** (`sbx policy allow network --sandbox NOMBRE`): la política global de la máquina, que vale también para los sandboxes que no son de la fábrica, no se toca.

- Al crear un sandbox (`sandbox_manager.sh crear`): el `issue-N` del bucle y el `verificar-…` de la red de seguridad. Si se queda a medias (sin red o sin identidad de git), se borra y la vuelta siguiente lo crea otra vez.
- En cada vuelta, al `issue-N` que ya existía (el bucle también llama a `crear`, que entonces solo le da la red): un cambio de `factory.red` llega solo, sin borrar nada. Los hosts que ya tiene no se repiten. Quitar un host de `factory.red` no se lo quita a los que ya existen: se borran (`factory/lib/sandbox_manager.sh rm`) y el bucle los crea otra vez.
- Al borrar un sandbox (`sandbox.sh sandbox rm`), se borran sus reglas: sbx las guarda aunque el sandbox ya no exista.

## Herramientas de `util/`

Acciones de bajo nivel que no saben nada de la fábrica (ni fases, ni Humano, ni `agents.config.js`), para poder llevarlas a otros proyectos. Están en inglés y se usan como `docker`: `factory/util/<herramienta>.sh <entidad> <acción> [argumentos]`. Sin acción, cada una lista sus entidades; con solo la entidad, sus acciones.

| Herramienta | Entidades | Para qué |
| --- | --- | --- |
| `factory/util/github.sh` | `repo`, `issue`, `comment`, `label`, `user` | Los issues del repositorio de la carpeta actual (o de `GH_REPO`), también su issue status (`issue status`, `issue set-status`) |
| `factory/util/kanban.sh` | `board`, `field`, `view`, `item` | Un tablero de GitHub Projects, de usuario u organización (`KANBAN_OWNER` y `KANBAN_NUMBER`). Una columna es el valor del campo `Status`: `item set REPO N Status Planeando` |
| `factory/util/sandbox.sh` | `template`, `sandbox`, `network`, `repo`, `daemon` | Sandboxes de sbx con un clon del repositorio: crear, listar los de una carpeta, ejecutar con límite de tiempo **dentro** del sandbox, los hosts a los que se puede conectar cada uno, traer una rama del host y subirla; reiniciar el daemon si sbx se ha actualizado |

Todas siguen las mismas reglas: los datos van a stdout y los errores a stderr; las preguntas (`exists`, `is-clean`, `can-write`...) salen con 0 (sí) o 1 (no); 2 es un error de uso y cualquier otro valor, un fallo. Crear y borrar son idempotentes.

## `lib/` y sus capas

```
factory.sh   cerrar.sh   tablero.sh   skills (host y sandbox)   factory.sh, verificar.sh y la persona
      \          |          |           /                          |
   lib/issue_manager.sh        lib/kanban_manager.sh      lib/sandbox_manager.sh   (saben de la fábrica)
      |               \              /                          |
 util/github.sh        util/kanban.sh                      util/sandbox.sh          (no saben de la fábrica)
```

- **`lib/issue_manager.sh`**: todo lo del issue, en el idioma de la fábrica (ver [abajo](#el-issue-libissue_managersh)).
- **`lib/elegir_issue.sh`**: qué issue coge el bucle ahora. Lee el filtro de `-i`/`--issue-filter` (un número es un issue; si no, la cuenta del autor), se lo pasa a `issue_manager.sh candidatos` y, entre los candidatos, prefiere los de Respondido y después los que están en el bucle (`en_el_bucle`). Las reglas de GitHub (estado, autor con permiso, bloqueos) siguen en `issue_manager.sh`. Se carga con `source`, solo desde `factory.sh`, y no escribe en el log: lo que cuenta va por stderr.
- **`lib/kanban_manager.sh crear | comprobar`**: crea o comprueba el tablero (columnas, vista `Kanban`, enlace al repositorio). No sabe nada de issues.
- **`lib/sandbox_manager.sh crear | ls | stop | rm | red | daemon | comprobar`**: los sandboxes de la fábrica (ver [Los sandboxes de la fábrica](#los-sandboxes-de-la-fábrica)). `crear` lo usan el bucle y `verificar.sh`: crea el sandbox con la plantilla, la identidad de git y la red de `factory.red`. Las demás acciones son para la persona. Es el único que lee `factory.red`.
- **`lib/comun.sh`**: lo que comparten los scripts y los managers, y que, a diferencia de `util/`, sí sabe de la fábrica: ir a la carpeta principal (aunque se lance desde un worktree), leer `agents.config.js`, la lista de estados de un issue (`lista_estados`), la ruta del worktree de un issue, el push sin las líneas `remote:`, los envoltorios `github`, `sandbox`, `issue` (de `issue_manager.sh`) y `sandbox_manager`, la carpeta de planes de un issue (`carpeta_issue`, `slug`) y lo que comparten el bucle y `cerrar.sh` para la telemetría (`siguiente_vuelta`, `anadir_linea`, `apuntar_red`). Se carga con `source` y al cargarse no hace nada: solo define funciones.

Para decidir dónde va una función: si te la llevarías a otro proyecto, va a `util/` como herramienta ejecutable; si es del issue, va a `issue_manager.sh`; si sabe de la fábrica y la usan dos scripts o más, va a `lib/comun.sh`; si solo la usa un script, se queda en él.

### El issue: `lib/issue_manager.sh`

`factory/lib/issue_manager.sh <orden> [argumentos] [--dry-run]`; sin orden, la ayuda. Habla de **estados** (Backlog, Pendiente, una fase, Humano, Respondido, Hecho), nunca de columnas, etiquetas, marcas ni status de GitHub.

| Orden | Qué hace | Quién la usa |
| --- | --- | --- |
| `preparar` | Crea o actualiza la etiqueta `agente trabajando` | `tablero.sh`, el bucle al arrancar |
| `sincronizar` | Los issues abiertos sin estado pasan a Backlog; los de Backlog, Pendiente y Respondido reciben su issue status | el bucle, en cada vuelta |
| `candidatos [--issue N \| --autor LOGIN]` | `N ESTADO` por issue que puede coger la fábrica: abierto, fuera de Backlog, autor con permiso de escritura y sin bloqueos, del más antiguo al más nuevo. Por stderr, los que salta (salvo los de Backlog y los que no pasan el filtro). Con `--issue` o `--autor`, solo ese issue o los de ese autor (sin distinguir mayúsculas) | el bucle |
| `estados` | `N ESTADO` por issue que tiene estado | el bucle (limpieza de sandboxes) |
| `estado N` | Su estado; Backlog si no tiene | el bucle, `dudas`, `cerrar`, `conflictos` |
| `mover N ESTADO` | Le pone el estado y su issue status | el bucle, `dudas`, `cerrar`, `conflictos` |
| `abierto N`, `titulo N` | Si está abierto (0/1) y su título | el bucle, `cerrar.sh`, `lib/comun.sh` |
| `leer N` | Título y cuerpo (de cualquier issue) | todos los skills |
| `comentarios N` | Los comentarios de la fábrica, sin marcas | todos los skills |
| `comentar N` | Publica un comentario de la fábrica (le pone la marca) | el bucle y todos los skills |
| `persona` | La cuenta a la que se menciona | los skills del host |
| `abrir-ronda N TIPO SHA TÍTULO` | Publica una ronda de Humano (marcas, título y mención) y pasa el issue a Humano | el bucle, `cerrar` |
| `respuesta N` | La ronda vigente y lo respondido después, en JSON, si vale; si no, el motivo y sale con 1 | el bucle (vuelta de respuesta) |
| `ultimo N TÍTULO [--desde FECHA]`, `editar ID` | El último comentario de la fábrica con ese título, y cambiar su texto | el bucle (telemetría de «Cerrado») |
| `trabajando N [--ver]`, `libre N`, `liberar-todos` | Marcar, consultar y quitar que un agente está trabajando en el issue | el bucle, `dudas`, `conflictos` |
| `cerrar N [--descartar]` | Lo cierra con un comentario de la fábrica, como completado o no planificado, y lo pasa a Hecho | `cerrar.sh` |

- **Los textos** se leen de stdin o de `--fichero F` (los skills usan `--fichero`: su lista de permisos no deja redirecciones). Llegan y salen **sin marcas**: las pone y las quita él.
- **Funciona en el host y en el sandbox.** `leer`, `comentarios`, `comentar` y `persona` solo usan `gh`, `jq` y el repositorio de la carpeta actual: ni node, ni `agents.config.js`, ni permiso de proyecto, que el sandbox no tiene. Las órdenes del estado leen la configuración: solo en el host.
- **`--dry-run`**: las órdenes que escriben no tocan nada y dicen por stderr lo que harían (`dry-run: el issue 12 pasaría a Humano (tablero: Humano; issue status: In review)`). Las que leen lo aceptan y lo ignoran. El bucle se lo pasa en `--dry-run`.
- Sale con 0 si va bien (o «sí»), 1 «no» o «no vale», 2 uso incorrecto y 3 error.

**Decisión: todo lo del issue pasa por `issue_manager.sh`.** *Contexto*: el estado de un issue está repartido en GitHub (columna del tablero, etiquetas, issue status, marcas en los comentarios), y cambiar cómo se guarda una cosa (Agent-ready, de campo del proyecto a etiqueta) obligaba a tocar el bucle, los scripts y los skills. *Decisión*: los scripts y los skills preguntan y cambian el estado del issue, leen y escriben comentarios y recogen las respuestas solo con `factory/lib/issue_manager.sh`, en términos de la fábrica; solo él usa `util/github.sh` y `util/kanban.sh` para issues. Es un ejecutable con órdenes, y no una biblioteca para `source`, porque los skills sin nadie delante solo pueden lanzar órdenes literales de su lista de permisos. *Consecuencias*: un cambio de almacenamiento solo toca `issue_manager.sh`; una orden nueva que usen los skills hay que añadirla también a las listas de permisos de `factory.sh`.

**Decisión: «listo para la fábrica» es la columna Pendiente, no una etiqueta.** *Contexto*: con la etiqueta `agent-ready`, un issue en Pendiente podía estar parado o listo, y en el tablero no se veía cuál; el issue status (Backlog o Todo) dependía de columna y etiqueta a la vez. *Decisión*: hay una columna **Backlog** delante de Pendiente; la persona aprueba un issue moviendo su tarjeta a Pendiente. Sin tarjeta, o sin columna, el issue está en Backlog: un fallo deja el issue fuera de la fábrica, nunca dentro. *Consecuencias*: cada columna tiene un solo issue status; el tablero dice qué está aprobado; aprobar exige permiso de escritura en el proyecto, en vez de `triage` en el repositorio, así que solo se invita al proyecto a quien aprobaría issues. El filtro de autor con permiso de escritura no cambia. Deja sitio para una fase de triaje entre Backlog y Pendiente.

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
