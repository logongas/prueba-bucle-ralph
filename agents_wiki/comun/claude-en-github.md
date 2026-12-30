---
type: tecnico
description: "Cómo usa este proyecto agent-cloud, del kit, para pedir a Claude u OpenCode un cambio en una rama desde GitHub Actions - cómo se lanza, los ficheros que hay en el repositorio, qué prepara la máquina, los secretos, las recetas que comprueban el resultado y la web de GitHub Pages"
tags: []
---

# Agentes en GitHub Actions con agent-cloud

Se le pide a Claude u OpenCode, desde GitHub, un cambio en una rama: lo programa en una máquina de GitHub y los commits se suben directamente a esa rama, sin pull request. Se hace con `agent-cloud`, de [agent-kit](https://github.com/logongas/agent-kit) (ADR-05 de [ADR.md](ADR.md)). Cómo funciona, cómo se lanza, qué se recibe, cuándo se cierra el issue, qué significa una ejecución en rojo y qué límites tiene está en su [documentación](https://github.com/logongas/agent-kit/blob/master/docs/AGENT-CLOUD.md). Aquí está solo lo propio de este proyecto.

## Cómo se lanza

Desde la terminal, en la rama en la que se quiere el cambio, o creando un issue con el formulario `agent-cloud` y poniéndole la etiqueta `agent-cloud`:

```bash
agent-cloud.sh "<qué hay que hacer>"
```

El repositorio es público: no se pone nada secreto en el prompt, en el plan ni en lo que escriben los tests.

## Qué hay en el repositorio

| Fichero | Qué es |
|---------|--------|
| `.github/workflows/agent-cloud.yml` | Al etiquetar un issue, llama al workflow compartido de agent-kit, siempre lo último de `master` |
| `.github/ISSUE_TEMPLATE/agent-cloud.yml` | El formulario del issue |
| `.github/actions/agent-cloud-preparar/action.yml` | Prepara la máquina: JDK 25, Node 24, `just`, Google Chrome, `npm ci` del cliente y el Chromium de Playwright (ver [Desarrollo](desarrollo.md)) |

Los tres salen de la rama por defecto, `master`: un cambio en ellos no vale hasta que está en ella. Los copió `agent-kit-install.sh --con-agent-cloud`, que no pisa los que ya existen.

## Secretos

`CLAUDE_CODE_OAUTH_TOKEN` es el token de la suscripción del dueño, para Claude. Caduca al año; el dueño lo renueva en su ordenador:

```bash
claude setup-token
gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo logongas/prueba-bucle-ralph
```

No se pega nunca en un chat, un issue ni un fichero. El secreto `OPENCODE_API_KEY` no está puesto: con OpenCode valen los modelos gratis `opencode/*`.

## Qué comprueba

Tras subir los commits, en otra máquina: `just setup`, `just build`, `just test-offline-fast`, `just start`, `just info` y `just test-online-slow` (ver [Desarrollo](desarrollo.md)). Si algo falla, la ejecución sale en rojo, pero los cambios siguen en la rama. Si se cambia el nombre o el comportamiento de estas recetas hay que tener en cuenta que agent-cloud las usa.

## Tests e2e y web

Los vídeos de `.run/videos/` y el informe de `cliente/playwright-report/` quedan en el artefacto `e2e` de la ejecución y se publican en <https://logongas.github.io/prueba-bucle-ralph/>, que es pública y solo tiene la última ejecución publicada.

En el repositorio, GitHub Pages tiene como origen GitHub Actions, y el environment `github-pages` solo admite ejecuciones desde `master`. Es configuración de GitHub, no está en el código.
