#!/usr/bin/env bash
# Saca la rama y el prompt del evento que ha lanzado el workflow (.inputs.rama y .inputs.prompt),
# comprueba que la rama es válida y existe en el repositorio, y los deja para los siguientes pasos.
# El texto de la petición nunca se evalúa ni se escribe en el log.
#
# Variables de entorno (todas obligatorias; GitHub Actions ya define las tres primeras):
#   GITHUB_EVENT_PATH  JSON del evento.
#   GITHUB_OUTPUT      Fichero de salidas del paso: se le añade "rama=<rama>".
#   GITHUB_REPOSITORY  Repositorio, como "propietario/nombre".
#   GH_TOKEN           Token con el que gh consulta la rama (basta "contents: read").
#                      En local se puede omitir si gh ya tiene la sesión iniciada.
#   FICHERO_PROMPT     Fichero en el que se escribe el prompt, tal cual, sin añadir nada.

set -euo pipefail

fallar() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

: "${GITHUB_EVENT_PATH:?falta la variable GITHUB_EVENT_PATH}"
: "${GITHUB_OUTPUT:?falta la variable GITHUB_OUTPUT}"
: "${GITHUB_REPOSITORY:?falta la variable GITHUB_REPOSITORY}"
: "${FICHERO_PROMPT:?falta la variable FICHERO_PROMPT}"

jq -e 'type == "object"' "$GITHUB_EVENT_PATH" >/dev/null 2>&1 ||
  fallar "no se puede leer el evento: GITHUB_EVENT_PATH no es un fichero con un objeto JSON."

# Cierto si la entrada es un texto con algo más que espacios.
hay_entrada() {
  jq -e --arg e "$1" '.inputs[$e]? | type == "string" and test("\\S")' "$GITHUB_EVENT_PATH" >/dev/null 2>&1
}

hay_entrada rama || fallar "falta la rama (entrada 'rama') o está vacía."
hay_entrada prompt || fallar "falta el prompt (entrada 'prompt') o está vacío."

# Se mira en jq porque $(...) quita los saltos de línea finales, y una rama con varias líneas
# podría colar otras salidas en GITHUB_OUTPUT.
jq -e '.inputs.rama | test("[[:cntrl:]]") | not' "$GITHUB_EVENT_PATH" >/dev/null ||
  fallar "el nombre de la rama no es válido: tiene saltos de línea u otros caracteres de control."
rama=$(jq -r '.inputs.rama' "$GITHUB_EVENT_PATH")

# --branch expande atajos como @{-1}: solo vale si devuelve exactamente lo que se le ha dado.
if ! normalizada=$(git check-ref-format --branch "$rama" 2>/dev/null) || [[ $normalizada != "$rama" ]]; then
  fallar "el nombre de la rama no es válido: $rama"
fi

codificada=$(jq -rn --arg rama "$rama" '$rama | @uri')
if ! respuesta=$(gh api "repos/$GITHUB_REPOSITORY/branches/$codificada" --jq '.name' 2>&1); then
  [[ $respuesta == *"HTTP 404"* ]] && fallar "la rama '$rama' no existe en $GITHUB_REPOSITORY."
  fallar "no se ha podido consultar la rama '$rama' en $GITHUB_REPOSITORY: $respuesta"
fi
# GitHub redirige las ramas renombradas: el nombre tiene que ser el pedido.
[[ $respuesta == "$rama" ]] || fallar "la rama '$rama' no existe en $GITHUB_REPOSITORY."

jq -j '.inputs.prompt' "$GITHUB_EVENT_PATH" >"$FICHERO_PROMPT"
printf 'rama=%s\n' "$rama" >>"$GITHUB_OUTPUT"
printf 'Petición leída: rama %s.\n' "$rama"
