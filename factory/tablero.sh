#!/usr/bin/env bash
# Crea o completa el tablero Kanban de la fábrica. Es idempotente.
#
#   factory/tablero.sh                    crea lo que falte
#   factory/tablero.sh --comprobar        no crea nada: sale con 0 si está todo bien
#   factory/tablero.sh --columna N        escribe la columna del issue N ("" si no está)
#   factory/tablero.sh --mover N COLUMNA  pone el issue N en esa columna (lo añade
#                                         al tablero si no está)
#   factory/tablero.sh --anadir N         si el issue N no está en el tablero, lo añade
#                                         en Pendiente y con Agent-ready a No
#   factory/tablero.sh --listar           una línea JSON por issue del tablero:
#                                         {"numero":N,"columna":"...","agent_ready":"..."}
#
# Lee agents.config.js: factory.fases y factory.tablero. Si no hay tablero,
# lo crea en la cuenta dueña del repositorio, lo enlaza al repositorio y
# escribe su número en factory.tablero.
#
# Columnas: el campo Status de serie del proyecto, con las opciones
# Pendiente, una por fase, Hecho y Humano. Las tarjetas las mueve siempre
# la fábrica. Al cambiar las opciones se borran las de serie (Todo, In
# Progress, Done), y GitHub desactiva las automatizaciones que las usaban.
# Se usa Status y no un campo propio porque la API solo crea vistas de
# tablero agrupadas por Status.
# Las opciones que sobran se borran solo si ninguna tarjeta las usa.
set -euo pipefail

uso() { echo "Uso: $0 [--comprobar | --columna N | --mover N COLUMNA | --anadir N | --listar]" >&2; exit 2; }
comprobar=0; modo=""
case "${1:-}" in
  --comprobar) comprobar=1 ;;
  --columna) [[ $# -eq 2 ]] || uso; modo=columna; issue="$2" ;;
  --mover) [[ $# -eq 3 ]] || uso; modo=mover; issue="$2"; columna="$3" ;;
  --anadir) [[ $# -eq 2 ]] || uso; modo=anadir; issue="$2" ;;
  --listar) [[ $# -eq 1 ]] || uso; modo=listar ;;
  "") ;;
  *) uso ;;
esac

raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
cd "$raiz"

config() {
  node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))'
}

cfg="$(config)"
dueno="$(gh repo view --json owner --jq .owner.login)"
repo="$(gh repo view --json name --jq .name)"
numero="$(jq -r '.factory.tablero // empty' <<<"$cfg")"
VISTA="Kanban"

# Opciones de Status en orden, con su color.
mapfile -t fases < <(jq -r '.factory.fases[].nombre' <<<"$cfg")
colores_fase=(BLUE YELLOW ORANGE PURPLE PINK)
deseadas='[]'
anade() { deseadas="$(jq -c --arg n "$1" --arg c "$2" '. + [{name:$n, color:$c}]' <<<"$deseadas")"; }
anade "Pendiente" GRAY
for i in "${!fases[@]}"; do anade "${fases[$i]}" "${colores_fase[$((i % ${#colores_fase[@]}))]}"; done
anade "Hecho" GREEN
anade "Humano" RED

fallos=()
falla() { fallos+=("$1"); }
info() { echo "$*"; }

gql() { gh api graphql "$@"; }

datos_proyecto() {
  gql -f query='query($o:String!,$n:Int!){ user(login:$o){ projectV2(number:$n){
      id title
      repositories(first:20){ nodes{ nameWithOwner } }
      views(first:20){ nodes{ id name layout } }
      fields(first:50){ nodes{
        ... on ProjectV2SingleSelectField{ id name options{ id name color description } }
        ... on ProjectV2FieldCommon{ id name } } } } } }' \
    -f o="$dueno" -F n="$1" --jq '.data.user.projectV2'
}

# Borra la vista de tabla "View 1" que trae todo proyecto nuevo. No la llama
# nadie: si algún día se quiere borrar, basta con llamarla después de cargar
# el proyecto (necesita $proyecto con sus vistas).
borrar_vista_por_defecto() {
  local vid
  vid="$(jq -r '.views.nodes[] | select(.name=="View 1") | .id' <<<"$proyecto")"
  [[ -n "$vid" ]] || { info "No hay vista View 1"; return 0; }
  gql -f query='mutation($v:ID!){ deleteProjectV2View(input:{viewId:$v}){ clientMutationId } }' -f v="$vid" >/dev/null
  info "Borrada la vista View 1"
}

# --- Proyecto ---------------------------------------------------------------
proyecto=""
if [[ -n "$numero" ]]; then
  proyecto="$(datos_proyecto "$numero" 2>/dev/null || true)"
  [[ "$proyecto" == "null" ]] && proyecto=""
fi

if [[ -z "$proyecto" && -n "$modo" ]]; then
  echo "No hay tablero: lanzar factory/tablero.sh" >&2; exit 1
fi

# Las tarjetas de issues de este repositorio, una por línea, con la forma
# {id, content:{number,type,repository}, status, "agent-ready"}.
# Consulta propia en vez de `gh project item-list`: esa pide todos los campos
# de cada tarjeta y gasta decenas de puntos de GraphQL por llamada (agotó el
# cupo de 5000 por hora con el bucle). Esta pide solo lo que se usa.
tarjetas() {
  local cursor="" pagina
  while :; do
    pagina="$(gql -f query='query($o:String!,$n:Int!,$c:String){ user(login:$o){ projectV2(number:$n){
        items(first:100, after:$c){ pageInfo{ hasNextPage endCursor } nodes{ id
          content{ __typename ... on Issue{ number repository{ nameWithOwner } } }
          status: fieldValueByName(name:"Status"){ ... on ProjectV2ItemFieldSingleSelectValue{ name } }
          ready: fieldValueByName(name:"Agent-ready"){ ... on ProjectV2ItemFieldSingleSelectValue{ name } } } } } } }' \
      -f o="$dueno" -F n="$numero" ${cursor:+-f c="$cursor"} --jq '.data.user.projectV2.items')"
    jq -c --arg r "$dueno/$repo" '.nodes[]
      | select(.content.__typename == "Issue" and .content.repository.nameWithOwner == $r)
      | {id, content: {number: .content.number, type: "Issue", repository: $r},
         status: (.status.name // null), "agent-ready": (.ready.name // null)}' <<<"$pagina"
    [[ "$(jq -r .pageInfo.hasNextPage <<<"$pagina")" == "true" ]] || break
    cursor="$(jq -r .pageInfo.endCursor <<<"$pagina")"
  done
}

# --- Columna de un issue, o moverlo -------------------------------------------
if [[ "$modo" == "columna" ]]; then
  tarjetas | jq -r --argjson n "$issue" 'select(.content.number == $n) | .status // ""' | head -1
  exit 0
fi
# Pone la opción OPCION del campo CAMPO (de selección única) en la tarjeta ITEM.
poner() {
  local item="$1" campo="$2" opcion="$3" f oid
  f="$(jq -c --arg c "$campo" '.fields.nodes[] | select(.name==$c)' <<<"$proyecto")"
  oid="$(jq -r --arg o "$opcion" '.options[] | select(.name==$o) | .id' <<<"$f")"
  [[ -n "$oid" ]] || { echo "El campo $campo no tiene la opción $opcion" >&2; exit 1; }
  gh project item-edit --id "$item" --project-id "$(jq -r .id <<<"$proyecto")" \
    --field-id "$(jq -r .id <<<"$f")" --single-select-option-id "$oid" >/dev/null
}

if [[ "$modo" == "listar" ]]; then
  tarjetas | jq -c '{numero: .content.number, columna: (.status // ""), agent_ready: (.["agent-ready"] // "")}'
  exit 0
fi
if [[ "$modo" == "anadir" ]]; then
  tarjetas | jq -e --argjson n "$issue" 'select(.content.number == $n)' >/dev/null && exit 0
  item="$(gh project item-add "$numero" --owner "$dueno" \
    --url "https://github.com/$dueno/$repo/issues/$issue" --format json --jq .id)"
  poner "$item" Status Pendiente; poner "$item" Agent-ready No
  echo "Issue $issue añadido al tablero (Pendiente, Agent-ready No)"
  exit 0
fi
if [[ "$modo" == "mover" ]]; then
  # item-add devuelve la tarjeta que ya existe si el issue ya está en el tablero.
  item="$(gh project item-add "$numero" --owner "$dueno" \
    --url "https://github.com/$dueno/$repo/issues/$issue" --format json --jq .id)"
  poner "$item" Status "$columna"
  echo "Issue $issue en $columna"
  exit 0
fi

if [[ -z "$proyecto" ]]; then
  if (( comprobar )); then
    if [[ -n "$numero" ]]; then falla "No existe el tablero $numero de $dueno"; else falla "agents.config.js no tiene factory.tablero"; fi
    printf 'Mal: %s\n' "${fallos[@]}" >&2
    exit 1
  fi
  numero="$(gh project create --owner "$dueno" --title "$repo" --format json --jq .number)"
  info "Creado el tablero $numero: $repo"
  if grep -q '^\s*tablero:' agents.config.js; then
    sed -i -E "s/^(\s*)tablero:.*/\1tablero: $numero,/" agents.config.js
  else
    sed -i -E "0,/^(\s*)plantilla:.*/s//&\n\1tablero: $numero,/" agents.config.js
  fi
  [[ "$(config | jq -r .factory.tablero)" == "$numero" ]] || { echo "No se pudo escribir factory.tablero en agents.config.js" >&2; exit 1; }
  info "Escrito factory.tablero: $numero en agents.config.js"
  proyecto="$(datos_proyecto "$numero")"
fi
pid="$(jq -r .id <<<"$proyecto")"

# --- Enlace con el repositorio ----------------------------------------------
if ! jq -e --arg r "$dueno/$repo" '.repositories.nodes | map(.nameWithOwner) | index($r)' <<<"$proyecto" >/dev/null; then
  if (( comprobar )); then falla "El tablero no está enlazado a $dueno/$repo"
  else gh project link "$numero" --owner "$dueno" --repo "$dueno/$repo" >/dev/null; info "Enlazado a $dueno/$repo"; fi
fi

# --- Status: las columnas ---------------------------------------------------
status="$(jq -c '.fields.nodes[] | select(.name=="Status")' <<<"$proyecto")"
[[ -n "$status" ]] || { echo "El tablero no tiene el campo Status" >&2; exit 1; }
actuales="$(jq -c '.options' <<<"$status")"

# Opciones que sobran y que usa alguna tarjeta: se conservan, al final.
usadas="$(tarjetas | jq -s -c '[.[].status // empty] | unique')"
sobran_usadas="$(jq -c --argjson d "$deseadas" --argjson u "$usadas" \
  '[.[] | select(.name as $n | ($d|map(.name)|index($n))==null and ($u|index($n))!=null)]' <<<"$actuales")"

# Lista final: las deseadas, con el id de la actual si ya existe (así no se
# pierden las tarjetas), y detrás las que sobran pero se usan.
final="$(jq -c --argjson a "$actuales" --argjson s "$sobran_usadas" '
  [ .[] as $o | ($a | map(select(.name==$o.name)) | first) as $e
    | if $e then {id:$e.id, name:$e.name, color:$e.color, description:($e.description // "")}
      else {name:$o.name, color:$o.color, description:""} end ]
  + [ $s[] | {id, name, color, description:(.description // "")} ]' <<<"$deseadas")"

if [[ "$(jq -c 'map(.name)' <<<"$final")" != "$(jq -c 'map(.name)' <<<"$actuales")" ]]; then
  if (( comprobar )); then
    falla "Las columnas (Status) son $(jq -r 'map(.name)|join(", ")' <<<"$actuales") y deberían ser $(jq -r 'map(.name)|join(", ")' <<<"$final")"
  else
    # Las opciones son una lista de objetos: solo se pueden pasar en JSON.
    jq -n --arg f "$(jq -r .id <<<"$status")" --argjson o "$final" '{
        query: "mutation($f:ID!,$o:[ProjectV2SingleSelectFieldOptionInput!]!){ updateProjectV2Field(input:{fieldId:$f, singleSelectOptions:$o}){ clientMutationId } }",
        variables: {f:$f, o:$o} }' | gh api graphql --input - >/dev/null
    info "Columnas: $(jq -r 'map(.name)|join(", ")' <<<"$final")"
  fi
fi

# --- Agent-ready ------------------------------------------------------------
ready="$(jq -c '.fields.nodes[] | select(.name=="Agent-ready")' <<<"$proyecto")"
if [[ -z "$ready" ]]; then
  if (( comprobar )); then falla "Falta el campo Agent-ready"
  else
    gh project field-create "$numero" --owner "$dueno" --name "Agent-ready" \
      --data-type SINGLE_SELECT --single-select-options "Yes,No" >/dev/null
    info "Creado el campo Agent-ready (Yes, No)"
  fi
else
  for o in Yes No; do
    jq -e --arg o "$o" '.options | map(.name) | index($o)' <<<"$ready" >/dev/null \
      || falla "Al campo Agent-ready le falta la opción $o (añadirla en la web)"
  done
fi

# --- Vista de tablero -------------------------------------------------------
if ! jq -e --arg v "$VISTA" '.views.nodes[] | select(.name==$v and .layout=="BOARD_LAYOUT")' <<<"$proyecto" >/dev/null; then
  if (( comprobar )); then falla "Falta la vista de tablero $VISTA"
  else
    gql -f query='mutation($p:ID!,$n:String!){ createProjectV2View(input:{projectId:$p, name:$n, layout:BOARD_LAYOUT}){ clientMutationId } }' \
      -f p="$pid" -f n="$VISTA" >/dev/null
    info "Creada la vista de tablero $VISTA"
  fi
fi

# --- Resultado --------------------------------------------------------------
url="https://github.com/users/$dueno/projects/$numero"
if (( ${#fallos[@]} )); then
  printf 'Mal: %s\n' "${fallos[@]}" >&2
  echo "Lanzar factory/tablero.sh para arreglarlo." >&2
  exit 1
fi
(( comprobar )) && echo "Tablero bien: $url" || echo "Tablero listo: $url"
