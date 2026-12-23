#!/usr/bin/env bash
# Saca la rama y el prompt del evento que ha lanzado el workflow, comprueba que la rama es válida y
# existe en el repositorio, y los deja para los siguientes pasos.
#   - workflow_dispatch: de .inputs.rama y .inputs.prompt.
#   - issues: del texto del issue (.issue.body), tal como lo deja el formulario: una línea
#     "### Rama", su valor, una línea "### Prompt" y su valor. La rama es la del primer "### Rama"
#     y el prompt, todo lo que hay tras el primer "### Prompt" posterior, aunque contenga otros
#     títulos. Se quitan las líneas en blanco que rodean a cada valor, los finales de línea "\r\n"
#     pasan a "\n" y un valor "_No response_" (campo sin rellenar) cuenta como vacío.
# El texto de la petición nunca se evalúa, y ni el texto del issue ni el prompt se escriben en el log.
#
# Variables de entorno (obligatorias salvo que se diga; GitHub Actions ya define las cuatro primeras):
#   GITHUB_EVENT_PATH  JSON del evento.
#   GITHUB_EVENT_NAME  Opcional: "issues" lee el issue y cualquier otro valor, las entradas. Si
#                      falta, se lee el issue cuando el evento trae .issue.
#   GITHUB_OUTPUT      Fichero de salidas del paso: se le añade "rama=<rama>".
#   GITHUB_REPOSITORY  Repositorio, como "propietario/nombre".
#   GH_TOKEN           Token con el que gh consulta la rama (basta "contents: read").
#                      En local se puede omitir si gh ya tiene la sesión iniciada.
#   FICHERO_PROMPT     Fichero en el que se escribe el prompt, sin añadir nada.
#   FICHERO_MOTIVO     Opcional: si la petición falla, se escribe en él el motivo, en una línea y
#                      apto para publicarlo como comentario: no repite nada de la petición (ni la
#                      rama). Si acaba bien no se toca. Ante un fallo inesperado, o si falta una
#                      variable obligatoria, puede no existir: quien lo lea pone un motivo genérico.

set -euo pipefail

# $1: motivo, sin nada que venga de la petición. $2 (opcional): detalle, que solo va al log.
fallar() {
  if [[ -n ${FICHERO_MOTIVO:-} ]]; then
    printf '%s\n' "$1" >"$FICHERO_MOTIVO"
  fi
  printf 'Error: %s\n' "$1" >&2
  if [[ -n ${2:-} ]]; then
    printf 'Detalle: %s\n' "$2" >&2
  fi
  exit 1
}

: "${GITHUB_EVENT_PATH:?falta la variable GITHUB_EVENT_PATH}"
: "${GITHUB_OUTPUT:?falta la variable GITHUB_OUTPUT}"
: "${GITHUB_REPOSITORY:?falta la variable GITHUB_REPOSITORY}"
: "${FICHERO_PROMPT:?falta la variable FICHERO_PROMPT}"

jq -e 'type == "object"' "$GITHUB_EVENT_PATH" >/dev/null 2>&1 ||
  fallar "no se puede leer el evento: GITHUB_EVENT_PATH no es un fichero con un objeto JSON."

evento=${GITHUB_EVENT_NAME:-}
if [[ -z $evento ]] && jq -e 'has("issue")' "$GITHUB_EVENT_PATH" >/dev/null; then
  evento=issues
fi

# La petición queda como {"rama": ..., "prompt": ...}, venga de donde venga.
if [[ $evento == issues ]]; then
  peticion=$(jq -c '
    def en_blanco: test("^\\s*$");
    # De una lista de líneas, el texto sin las líneas en blanco de los extremos.
    def valor:
      . as $lineas
      | [range(length) | select($lineas[.] | en_blanco | not)] as $llenas
      | (if $llenas == [] then "" else $lineas[$llenas[0]:$llenas[-1] + 1] | join("\n") end)
      | if . == "_No response_" then "" else . end;
    (.issue.body? // "" | tostring | split("\n") | map(sub("\r$"; ""))) as $lineas
    | ($lineas | index(["### Rama"])) as $rama
    | if $rama == null then empty else
        $lineas[$rama + 1:]
        | index(["### Prompt"]) as $prompt
        | if $prompt == null then empty else
            {rama: (.[:$prompt] | valor), prompt: (.[$prompt + 1:] | valor)}
          end
      end
  ' "$GITHUB_EVENT_PATH") || fallar "no se puede leer el texto del issue."
  [[ -n $peticion ]] ||
    fallar "el issue no tiene el formato del formulario: hacen falta una línea '### Rama' y después una línea '### Prompt'. Crea el issue con el formulario 'Claude'."
  donde_rama="el campo 'Rama' del issue"
  donde_prompt="el campo 'Prompt' del issue"
else
  peticion=$(jq -c '{rama: .inputs.rama?, prompt: .inputs.prompt?}' "$GITHUB_EVENT_PATH")
  donde_rama="la entrada 'rama'"
  donde_prompt="la entrada 'prompt'"
fi

# Cierto si el campo de la petición es un texto con algo más que espacios.
hay_campo() {
  jq -e --arg c "$1" '.[$c] | type == "string" and test("\\S")' <<<"$peticion" >/dev/null
}

hay_campo rama || fallar "falta la rama ($donde_rama) o está vacía."
hay_campo prompt || fallar "falta el prompt ($donde_prompt) o está vacío."

# Se mira en jq porque $(...) quita los saltos de línea finales, y una rama con varias líneas
# podría colar otras salidas en GITHUB_OUTPUT.
jq -e '.rama | test("[[:cntrl:]]") | not' <<<"$peticion" >/dev/null ||
  fallar "el nombre de la rama no es válido: tiene saltos de línea u otros caracteres de control."
rama=$(jq -r '.rama' <<<"$peticion")

# --branch expande atajos como @{-1}: solo vale si devuelve exactamente lo que se le ha dado.
if ! normalizada=$(git check-ref-format --branch "$rama" 2>/dev/null) || [[ $normalizada != "$rama" ]]; then
  fallar "el nombre de la rama no es válido."
fi

codificada=$(jq -rn --arg rama "$rama" '$rama | @uri')
if ! respuesta=$(gh api "repos/$GITHUB_REPOSITORY/branches/$codificada" --jq '.name' 2>&1); then
  [[ $respuesta == *"HTTP 404"* ]] && fallar "la rama indicada no existe en el repositorio." "rama '$rama'"
  fallar "no se ha podido consultar la rama indicada en el repositorio." "rama '$rama': $respuesta"
fi
# GitHub redirige las ramas renombradas: el nombre tiene que ser el pedido.
[[ $respuesta == "$rama" ]] || fallar "la rama indicada no existe en el repositorio." "rama '$rama'"

jq -j '.prompt' <<<"$peticion" >"$FICHERO_PROMPT"
printf 'rama=%s\n' "$rama" >>"$GITHUB_OUTPUT"
printf 'Petición leída: rama %s.\n' "$rama"
