# Factory: bucle de Ralph

Lleva cada issue del repositorio por sus fases, una vuelta tras otra. En cada vuelta, `do-factory-siguiente-fase` decide en el host en qué fase está el issue y, si es una fase de la lista, su skill hace una unidad de trabajo dentro del sandbox del issue (`sbx`).

## Claves de `agents.config.js` que lee

Todas van dentro de `factory`:

- `plantilla`: nombre de la plantilla de sbx con la que se crea el sandbox de cada issue (`issue-1`, `issue-2`...). Se construye con `factory/sandbox/construir.sh`.
- `fases`: las fases que tienen skill. Humano y Hecho existen siempre y no van en la lista.
  - `nombre`: nombre de la fase y de su columna en el tablero.
  - `skill`: skill que se lanza en esa fase, con la carpeta del issue y el motivo de `do-factory-siguiente-fase` como argumentos.
- `rama`: rama de desarrollo. De ella salen las ramas de los issues (`issue-N`) y en ella se fusionan, con `git merge --squash`. No es la rama principal del repositorio.
- `tablero`: número del tablero Kanban. Lo escribe `factory/tablero.sh` al crearlo.

El orden de `fases` no es un camino obligatorio: solo sirve para desempatar cuando hay varias fases sin terminar. Qué hace cada fase y cuándo está terminada lo dicen las secciones "Cuándo toca" y "Terminada cuando" del `SKILL.md` de su skill, que es lo que lee `do-factory-siguiente-fase`.

También lee `planes`: la carpeta de cada issue es `<planes>/<número>-<slug>/`.

La fábrica no toca la rama principal del repositorio (`master`): trabaja solo con `factory.rama`.

## Tablero

```bash
factory/tablero.sh              # crea o completa el tablero
factory/tablero.sh --comprobar  # no crea nada: dice si está bien (lo usa factory.sh al arrancar)
```

Crea el tablero en la cuenta dueña del repositorio, con el nombre del repositorio, lo enlaza a él y guarda su número en `factory.tablero`. Es idempotente: hay que relanzarlo cuando cambian las fases.

- **Columnas**: las opciones del campo `Status` de serie del proyecto, que son Pendiente, una por fase, Hecho y Humano. Las tarjetas las mueve siempre la fábrica. Al cambiar las opciones se borran las de serie (Todo, In Progress, Done), y GitHub desactiva las automatizaciones que las usaban. No es un campo `Fase` propio porque la API de GitHub solo crea vistas de tablero agrupadas por `Status`, y `Status` no se puede renombrar.
- **Opciones que sobran** (una fase quitada de la configuración): se borran solo si ninguna tarjeta las usa; si no, se quedan al final. Las que siguen conservan su id, así que las tarjetas no pierden la columna.
- **Agent-ready**: campo de selección única con Yes y No. Lo cambia solo la persona.
- **Vista `Kanban`**: de tablero, agrupada por `Status`. La vista de tabla "View 1" que trae todo proyecto se deja; para borrarla está la función `borrar_vista_por_defecto` del script, que no llama nadie.

## Plantilla

```bash
factory/sandbox/construir.sh
```

Hay que repetirlo cada vez que cambie `factory/sandbox/Dockerfile`.
