# Factory: bucle de Ralph

Lleva cada issue del repositorio por sus fases, una vuelta tras otra. En cada vuelta, `do-factory-siguiente-fase` decide en el host en qué fase está el issue y, si es una fase de la lista, su skill hace una unidad de trabajo dentro del sandbox del issue (`sbx`).

## Claves de `agents.config.js` que lee

Todas van dentro de `factory`:

- `plantilla`: nombre de la plantilla de sbx con la que se crea el sandbox de cada issue (`issue-1`, `issue-2`...). Se construye con `factory/sandbox/construir.sh`.
- `fases`: las fases que tienen skill. Humano y Hecho existen siempre y no van en la lista.
  - `nombre`: nombre de la fase y de su columna en el tablero.
  - `skill`: skill que se lanza en esa fase, con la carpeta del issue y el motivo de `do-factory-siguiente-fase` como argumentos.
- `tablero`: número del tablero Kanban. Lo escribe `factory/tablero.sh` al crearlo.

El orden de `fases` no es un camino obligatorio: solo sirve para desempatar cuando hay varias fases sin terminar. Qué hace cada fase y cuándo está terminada lo dicen las secciones "Cuándo toca" y "Terminada cuando" del `SKILL.md` de su skill, que es lo que lee `do-factory-siguiente-fase`.

También lee `planes`: la carpeta de cada issue es `<planes>/<número>-<slug>/`.

La rama principal no se configura: sale de `origin/HEAD`.

## Plantilla

```bash
factory/sandbox/construir.sh
```

Hay que repetirlo cada vez que cambie `factory/sandbox/Dockerfile`.
