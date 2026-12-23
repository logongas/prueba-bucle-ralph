---
type: tecnico
description: "Cómo se lanza Claude Code desde GitHub Actions sobre una rama: el secreto y cómo se renueva, los jobs y sus permisos, dónde quedan los cambios y las reglas de seguridad"
tags: []
---

# Claude en GitHub Actions

El workflow `Claude` pide desde GitHub un cambio en una rama: Claude Code lo programa en una máquina de GitHub y los commits se suben directamente a esa rama, sin pull request. Se usa `claude -p`, no la action oficial (ADR-05 de [ADR.md](ADR.md)).

## Cómo se lanza

A mano, desde la pestaña Actions de GitHub (workflow `Claude`) o con `gh`:

```bash
gh workflow run claude.yml --ref master -f rama=<rama> -f prompt='<qué hay que hacer>'
gh run watch
```

- Las dos entradas son obligatorias. La rama tiene que existir: no se crea, y si no existe la ejecución falla antes de lanzar Claude.
- Solo lo puede lanzar quien tiene permiso de escritura en el repositorio.
- **El prompt es público**: el repositorio lo es, GitHub imprime las entradas del lanzamiento en el log de los jobs y el prompt queda además en el artefacto `claude-prompt`. No se pone en él nada secreto.
- Dos ejecuciones sobre la misma rama van en cola.
- GitHub solo ofrece el botón de lanzar a mano si el workflow está en la rama por defecto, `master`.

Claude usa siempre el modelo Sonnet y no pide permiso para nada (`--dangerously-skip-permissions`). Se le indica que lea `AGENTS.md`, que no tiene a quién preguntar, que compruebe su trabajo con las recetas de `just` y que no haga push (`.github/claude/ejecutar-claude.sh`). No hay tope propio de tiempo ni de gasto. El gasto va contra la suscripción del dueño.

## Qué pasa con los cambios

- Lo que Claude deja sin commitear se commitea como `chore: Cambios de Claude que quedaban sin commitear`.
- Los commits nuevos se guardan 30 días en el artefacto `claude-bundle` (un `git bundle` con la referencia `refs/claude/resultado`), y desde él se suben a la rama. Si Claude no deja ninguno, no es un error.
- Si Claude falla, la ejecución sale en rojo, pero lo que haya dejado se sube igual.
- Si la rama ha avanzado mientras Claude trabajaba, se hace un rebase. Si hay conflicto no se fuerza nada: la ejecución falla y los commits quedan en el artefacto. Tampoco se sube si Claude deja commits distintos en la rama de trabajo y fuera de ella.
- GitHub rechaza que se suban con el `GITHUB_TOKEN` cambios en `.github/workflows/`: esos no se pueden pedir a Claude por aquí.

## El secreto

Claude se autentica con el token de la suscripción del dueño, guardado en el secreto del repositorio `CLAUDE_CODE_OAUTH_TOKEN`. Caduca al año. Para crearlo o renovarlo, el dueño, en su ordenador:

1. `claude setup-token`, y lo aprueba en el navegador.
2. `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo logongas/prueba-bucle-ralph`, y pega el token cuando lo pide.

El token no se pega nunca en un chat, un issue ni un fichero.

## Cómo está hecho

| Fichero | Qué es |
|---------|--------|
| `.github/workflows/claude.yml` | La entrada: comprueba quién lo pide y llama al siguiente, con una cola por rama |
| `.github/workflows/claude-ejecutar.yml` | El trabajo (`workflow_call`). Está aparte para que la cola lo cubra entero |
| `.github/actions/preparar-ubuntu/action.yml` | Instala en el runner lo que necesita el proyecto (ver [Desarrollo](desarrollo.md)) |
| `.github/claude/*.sh` | Los pasos con lógica, que así se pueden probar en local |

| Job | Qué hace | Permisos del `GITHUB_TOKEN` | Token de Claude |
|-----|----------|-----------------------------|-----------------|
| `permiso` | Comprueba el permiso, lee la rama y el prompt, mira que la rama exista y deja el prompt como artefacto | `contents: read` | No |
| `ejecutar` | Llama a `claude-ejecutar.yml`, con los dos jobs siguientes | `contents: write` | Lo recibe y lo pasa |
| `trabajar` | Prepara Ubuntu, lanza Claude y guarda sus commits como artefacto | `contents: read` | Sí, solo en el paso que lanza a Claude |
| `subir` | Sube los commits a la rama | `contents: write` | No |

## Reglas de seguridad

El repositorio es público. Se impide que alguien sin escritura ponga a Claude a trabajar; quienes la tienen son de confianza. Todo cambio en estos workflows las respeta:

1. Solo se ejecuta si el permiso es `write` o `admin`, tanto de quien lanzó como de quien relanza. Cualquier otro valor, o un error al consultarlo, es un no.
2. El prompt, la rama y cualquier texto que venga de fuera **nunca** van en un `${{ }}` dentro de un `run:`. Se leen con `jq` de `$GITHUB_EVENT_PATH` o se pasan por `env:`, y siempre entre comillas.
3. A Claude no se le da el `GITHUB_TOKEN`: el checkout de la rama de trabajo en `trabajar` lleva `persist-credentials: false`.
4. El token de Claude solo está en el `env:` del paso que lo lanza.
5. El log y los artefactos de un repositorio público son públicos: no se vuelca en ellos la conversación de Claude y no se usa `--verbose`.
6. `permissions: {}` en cada workflow, y en cada job solo lo que necesita. El job que llama a otro workflow concede la suma de lo que piden los de dentro.
7. Las actions, de GitHub o de terceros, se fijan por el SHA completo de su commit, con la versión en un comentario.
8. Los `.sh` y las actions del proyecto se cogen de la rama por defecto, no de la de trabajo, que puede no tenerlos o haberlos cambiado. Por eso hay dos checkouts: `ci/` (rama por defecto) y `proyecto/` (rama de trabajo).
