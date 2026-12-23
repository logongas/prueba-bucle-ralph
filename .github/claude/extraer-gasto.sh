#!/usr/bin/env bash
# Saca del JSON de Claude los números del gasto. El fichero que escribe se publica como artefacto,
# así que solo lleva lo que está en la lista: números, un booleano y los nombres de los modelos.
# Nunca "result" ni ningún otro texto. Si no hay un resultado de Claude, no crea el fichero y
# acaba bien: del error se ocupa resultado-claude.sh.
#
# Variables de entorno (todas obligatorias):
#   FICHERO_RESULTADO  JSON que ha dejado "claude -p --output-format json".
#   FICHERO_GASTO      Fichero que se crea.
#   GITHUB_OUTPUT      Fichero de salidas del paso: se le añade "hay-gasto=true|false".

set -euo pipefail

: "${FICHERO_RESULTADO:?falta la variable FICHERO_RESULTADO}"
: "${FICHERO_GASTO:?falta la variable FICHERO_GASTO}"
: "${GITHUB_OUTPUT:?falta la variable GITHUB_OUTPUT}"

# -s y la condición: el fichero tiene que ser exactamente un objeto de resultado, igual que en
# resultado-claude.sh. Lo que no tenga el tipo esperado se omite. El nombre de un modelo es la
# única cadena que sale, y por eso tiene que parecer un identificador de modelo.
# shellcheck disable=SC2016 # Las variables son de jq.
filtro='
  def numeros($campos):
    . as $origen
    | reduce $campos[] as $campo ({};
        if ($origen[$campo] | type) == "number" then .[$campo] = $origen[$campo] else . end);

  if length == 1 and (.[0] | type == "object" and (.is_error | type == "boolean")) then
    .[0]
    | numeros(["total_cost_usd", "num_turns", "duration_ms"])
      + {is_error}
      + if (.modelUsage | type) == "object" then
          {modelUsage: (.modelUsage
            | with_entries(select(
                (.key | test("\\Aclaude-[a-z0-9.:@\\[\\]-]{1,80}\\z")) and (.value | type) == "object"))
            | map_values(numeros(["costUSD", "inputTokens", "outputTokens",
                                  "cacheReadInputTokens", "cacheCreationInputTokens"])))}
        else {} end
  else empty end'

# Los mensajes de jq se callan porque pueden citar el texto del JSON.
if jq -es "$filtro" "$FICHERO_RESULTADO" >"$FICHERO_GASTO" 2>/dev/null; then
  echo "hay-gasto=true" >>"$GITHUB_OUTPUT"
  echo "Gasto apuntado."
else
  rm -f "$FICHERO_GASTO"
  echo "hay-gasto=false" >>"$GITHUB_OUTPUT"
  echo "Claude no ha dejado un resultado: no se conoce el gasto."
fi
