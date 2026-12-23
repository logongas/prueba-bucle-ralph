#!/usr/bin/env bash
# Lanza Claude Code sobre el proyecto de la carpeta actual, con el prompt por la entrada estándar.
# Ni el prompt ni nada de lo que escribe Claude sale en el log: la salida va a ficheros.
# Acaba bien aunque Claude falle: de eso se ocupa resultado-claude.sh, después de guardar los cambios.
#
# Variables de entorno (todas obligatorias):
#   CLAUDE_CODE_OAUTH_TOKEN  Token con el que se autentica Claude Code.
#   FICHERO_PROMPT           Fichero con el prompt.
#   FICHERO_RESULTADO        Fichero en el que se escribe el JSON de Claude.
#   FICHERO_ERRORES          Fichero en el que se escribe su salida de error.
#   GITHUB_OUTPUT            Fichero de salidas del paso: se le añade "codigo=<código de salida>".

set -euo pipefail

: "${CLAUDE_CODE_OAUTH_TOKEN:?falta el secreto CLAUDE_CODE_OAUTH_TOKEN}"
: "${FICHERO_PROMPT:?falta la variable FICHERO_PROMPT}"
: "${FICHERO_RESULTADO:?falta la variable FICHERO_RESULTADO}"
: "${FICHERO_ERRORES:?falta la variable FICHERO_ERRORES}"
: "${GITHUB_OUTPUT:?falta la variable GITHUB_OUTPUT}"

# Tendría prioridad sobre el token de la suscripción.
unset ANTHROPIC_API_KEY

instrucciones='Antes de empezar, lee el fichero AGENTS.md de la raíz del proyecto y haz lo que dice.
Trabajas en una máquina de GitHub Actions, sin nadie a quien preguntar: si algo no está claro, decide tú.
Comprueba tu trabajo con las recetas de just (just build, just test-offline-fast...).
No hagas git push ni cambies de rama: de subir los commits se ocupa el workflow.'

codigo=0
claude -p --model sonnet --dangerously-skip-permissions --output-format json \
  --append-system-prompt "$instrucciones" \
  <"$FICHERO_PROMPT" >"$FICHERO_RESULTADO" 2>"$FICHERO_ERRORES" || codigo=$?

printf 'codigo=%s\n' "$codigo" >>"$GITHUB_OUTPUT"
printf 'Claude ha terminado con el código %s.\n' "$codigo"
