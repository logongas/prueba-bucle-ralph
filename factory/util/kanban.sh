#!/usr/bin/env bash
# Low-level actions on a GitHub Projects (v2) board. Knows nothing about the
# project that uses it.
# Usage: <entity> <action> [args]. Run it without arguments for help.
#
# The board is the one in KANBAN_OWNER (user or organization login) and
# KANBAN_NUMBER (the project number). "board create" only needs KANBAN_OWNER.
# REPO is "owner/name". Uses the gh session (scope "project").
#
# Exit codes: 0 ok (or "yes" for exists/is-linked), 1 "no" for exists/is-linked,
# 2 wrong usage, any other value an error. Data goes to stdout, errors to stderr.
#
# Cost: GitHub GraphQL allows 5000 points per hour. Every action here asks only
# for what it needs (a few points); "gh project item-list" costs hundreds.
set -euo pipefail
shopt -s inherit_errexit

prog="factory/util/kanban.sh"

main() {
  local entity="${1:-}"; shift || true
  case "$entity" in
    board|field|view|item) "$entity" "$@" ;;
    ""|-h|--help|help) help_main ;;
    *) usage "unknown entity: $entity" ;;
  esac
}

usage() { echo "$prog: $*" >&2; echo "Run '$prog' for help." >&2; exit 2; }
die() { echo "$prog: $*" >&2; exit 3; }
need_owner() { [[ -n "${KANBAN_OWNER:-}" ]] || usage "KANBAN_OWNER is not set"; }
need_board() { need_owner; [[ "${KANBAN_NUMBER:-}" =~ ^[0-9]+$ ]] || usage "KANBAN_NUMBER is not set"; }
need_args() { local n="$1"; shift; (( $# >= n )) || usage "missing arguments"; }

gql() { gh api graphql "$@"; }

# The project (id, url, linked repositories, views and fields), or "null" if it
# does not exist. Any other error (network, session) is an error, not "no".
project() {
  local out err rc=0
  err="$(mktemp)"
  out="$(project_query 2>"$err")" || rc=$?
  if (( rc )); then
    if grep -c "Could not resolve to a ProjectV2" "$err" >/dev/null; then rm -f "$err"; echo null; return 0; fi
    cat "$err" >&2; rm -f "$err"; die "cannot read board $KANBAN_NUMBER of $KANBAN_OWNER"
  fi
  rm -f "$err"
  [[ -n "$out" ]] && echo "$out" || echo null
}
# shellcheck disable=SC2016  # los $ de las comillas simples son variables de GraphQL, no de bash
project_query() {
  gql -f query='query($o:String!,$n:Int!){ repositoryOwner(login:$o){ ... on ProjectV2Owner { projectV2(number:$n){
      id url
      repositories(first:50){ nodes{ nameWithOwner } }
      views(first:50){ nodes{ id name layout } }
      fields(first:50){ nodes{
        __typename
        ... on ProjectV2SingleSelectField{ id name dataType options{ id name color description } }
        ... on ProjectV2FieldCommon{ id name dataType } } } } } } }' \
    -f o="$KANBAN_OWNER" -F n="$KANBAN_NUMBER" --jq '.data.repositoryOwner.projectV2'
}
project_or_die() {
  local p; p="$(project)" || exit $?
  [[ "$p" != "null" && -n "$p" ]] || die "board $KANBAN_NUMBER of $KANBAN_OWNER does not exist"
  echo "$p"
}
# Loads the project into P, or stops: a die inside "$(...)" does not stop the script.
need_project() { need_board; P="$(project_or_die)" || exit $?; }
field_json() { jq -c --arg f "$2" '.fields.nodes[] | select(.name==$f)' <<<"$1"; }

# --- board -------------------------------------------------------------------
board() {
  local a="${1:-}"; shift || true
  case "$a" in
    create) need_owner; need_args 1 "$@"
      gh project create --owner "$KANBAN_OWNER" --title "$1" --format json --jq .number ;;
    exists) need_board
      local p; p="$(project)"
      [[ "$p" != "null" ]] ;;
    url) need_project
      jq -r .url <<<"$P" ;;
    link) need_board; need_args 1 "$@"
      gh project link "$KANBAN_NUMBER" --owner "$KANBAN_OWNER" --repo "$1" >/dev/null ;;
    is-linked) need_project; need_args 1 "$@"
      jq -e --arg r "$1" '.repositories.nodes | map(.nameWithOwner) | index($r) != null' \
        <<<"$P" >/dev/null ;;
    "") help_board ;;
    *) usage "unknown action: board $a" ;;
  esac
}

# --- field -------------------------------------------------------------------
field() {
  local a="${1:-}"; shift || true
  case "$a" in
    ls) need_project
      jq -r '.fields.nodes[] | select(.name) | "\(.name)\t\(.dataType)"' <<<"$P" ;;
    exists) need_project; need_args 1 "$@"
      [[ -n "$(field_json "$P" "$1")" ]] ;;
    create) need_board; need_args 2 "$@"
      local name="$1"; shift
      gh project field-create "$KANBAN_NUMBER" --owner "$KANBAN_OWNER" --name "$name" \
        --data-type SINGLE_SELECT --single-select-options "$(IFS=,; echo "$*")" >/dev/null ;;
    options) need_project; need_args 1 "$@"
      local f; f="$(field_json "$P" "$1")"
      [[ -n "$f" ]] || die "the field $1 does not exist"
      jq -r '.options[]?.name' <<<"$f" ;;
    set-options) need_board; need_args 2 "$@"
      field_set_options "$@" ;;
    "") help_field ;;
    *) usage "unknown action: field $a" ;;
  esac
}

field_set_options() {
  local name="$1"; shift
  local p f wanted='[]' o n c used extra final
  p="$(project_or_die)"; f="$(field_json "$p" "$name")"
  [[ -n "$f" ]] || die "the field $name does not exist"
  jq -e '.options' <<<"$f" >/dev/null || die "the field $name is not single-select"
  for o in "$@"; do
    n="${o%%:*}"; c=""; [[ "$o" == *:* ]] && c="${o#*:}"
    wanted="$(jq -c --arg n "$n" --arg c "$c" '. + [{name:$n, color:$c}]' <<<"$wanted")"
  done
  # Options in use by some card.
  used="$(items_raw "" "$name" | jq -s -c --arg f "$name" '[.[].fields[$f] | select(. != "")] | unique')"
  extra="$(jq -c --argjson w "$wanted" --argjson u "$used" \
    '[.options[] | select(.name as $n | ($w|map(.name)|index($n))==null and ($u|index($n))!=null)]' <<<"$f")"
  final="$(jq -c --argjson cur "$(jq -c .options <<<"$f")" --argjson x "$extra" '
    [ .[] as $o | ($cur | map(select(.name==$o.name)) | first) as $e
      | if $e then {id:$e.id, name:$e.name,
                    color:(if $o.color != "" then $o.color else $e.color end),
                    description:($e.description // "")}
        else {name:$o.name, color:(if $o.color != "" then $o.color else "GRAY" end), description:""} end ]
    + [ $x[] | {id, name, color, description:(.description // "")} ]' <<<"$wanted")"
  # Nothing to do if names and colors are already the same.
  [[ "$(jq -c 'map([.name,.color])' <<<"$final")" == "$(jq -c '.options | map([.name,.color])' <<<"$f")" ]] && return 0
  # The options are a list of objects: they can only be sent as JSON.
  jq -n --arg f "$(jq -r .id <<<"$f")" --argjson o "$final" '{
      query: "mutation($f:ID!,$o:[ProjectV2SingleSelectFieldOptionInput!]!){ updateProjectV2Field(input:{fieldId:$f, singleSelectOptions:$o}){ clientMutationId } }",
      variables: {f:$f, o:$o} }' | gh api graphql --input - >/dev/null
}

# --- view --------------------------------------------------------------------
layout_of() {
  case "$1" in
    board) echo BOARD_LAYOUT ;; table) echo TABLE_LAYOUT ;; roadmap) echo ROADMAP_LAYOUT ;;
    *) usage "unknown layout: $1 (board, table or roadmap)" ;;
  esac
}
# shellcheck disable=SC2016  # los $ de las comillas simples son variables de GraphQL, no de bash
view() {
  local a="${1:-}"; shift || true
  local name="" layout=""
  if [[ "$a" == exists || "$a" == create ]]; then
    while (( $# )); do
      case "$1" in
        --layout) [[ $# -ge 2 ]] || usage "--layout needs a value"; layout="$(layout_of "$2")"; shift 2 ;;
        -*) usage "unknown flag: $1" ;;
        *) [[ -z "$name" ]] || usage "too many arguments"; name="$1"; shift ;;
      esac
    done
    [[ -n "$name" ]] || usage "missing the view name"
  fi
  case "$a" in
    ls) need_project
      jq -r '.views.nodes[] | "\(.name)\t\(.layout)"' <<<"$P" ;;
    exists) need_project
      jq -e --arg n "$name" --arg l "$layout" \
        '[.views.nodes[] | select(.name==$n and ($l=="" or .layout==$l))] | length > 0' \
        <<<"$P" >/dev/null ;;
    create) need_project
      gql -f query='mutation($p:ID!,$n:String!,$l:ProjectV2ViewLayout!){ createProjectV2View(input:{projectId:$p, name:$n, layout:$l}){ clientMutationId } }' \
        -f p="$(jq -r .id <<<"$P")" -f n="$name" -f l="${layout:-BOARD_LAYOUT}" >/dev/null ;;
    rm) need_project; need_args 1 "$@"
      local id; id="$(jq -r --arg n "$1" '.views.nodes[] | select(.name==$n) | .id' <<<"$P" | head -1)"
      [[ -n "$id" ]] || die "there is no view called $1"
      gql -f query='mutation($v:ID!){ deleteProjectV2View(input:{viewId:$v}){ clientMutationId } }' -f v="$id" >/dev/null ;;
    "") help_view ;;
    *) usage "unknown action: view $a" ;;
  esac
}

# --- item --------------------------------------------------------------------
# The cards of the board, one JSON line each: {number, id, repo, fields:{F:value}}.
# REPO "" means every repository. Only issues (not pull requests or drafts).
# shellcheck disable=SC2016  # los $ de las comillas simples son variables de GraphQL, no de bash
items_raw() {
  local repo="$1"; shift
  local fields=("$@") sel="" i cursor="" page
  (( ${#fields[@]} )) || fields=(Status)
  for i in "${!fields[@]}"; do
    sel+=" f$i: fieldValueByName(name:$(jq -Rn --arg s "${fields[$i]}" '$s')){
      ... on ProjectV2ItemFieldSingleSelectValue{ name }
      ... on ProjectV2ItemFieldTextValue{ text }
      ... on ProjectV2ItemFieldNumberValue{ number }
      ... on ProjectV2ItemFieldDateValue{ date } }"
  done
  local names; names="$(printf '%s\n' "${fields[@]}" | jq -R . | jq -s -c .)"
  while :; do
    page="$(gql -f query='query($o:String!,$n:Int!,$c:String){ repositoryOwner(login:$o){ ... on ProjectV2Owner { projectV2(number:$n){
        items(first:100, after:$c){ pageInfo{ hasNextPage endCursor } nodes{ id
          content{ __typename ... on Issue{ number repository{ nameWithOwner } } }
          '"$sel"' } } } } } }' \
      -f o="$KANBAN_OWNER" -F n="$KANBAN_NUMBER" ${cursor:+-f c="$cursor"} \
      --jq '.data.repositoryOwner.projectV2.items')" || die "cannot read the cards of board $KANBAN_NUMBER"
    [[ "$page" != "null" ]] || die "board $KANBAN_NUMBER of $KANBAN_OWNER does not exist"
    jq -c --arg r "$repo" --argjson names "$names" '.nodes[]
      | select(.content.__typename == "Issue" and ($r == "" or .content.repository.nameWithOwner == $r))
      | . as $it
      | {number: .content.number, id, repo: .content.repository.nameWithOwner,
         fields: ([range(0; $names|length) as $i
                   | {key: $names[$i],
                      value: ($it["f\($i)"] // {} | (.name // .text // .number // .date // "") | tostring)}]
                  | from_entries)}' <<<"$page"
    [[ "$(jq -r .pageInfo.hasNextPage <<<"$page")" == "true" ]] || break
    cursor="$(jq -r .pageInfo.endCursor <<<"$page")"
  done
}

item_add() {
  local repo="$1" issue="$2"
  gh project item-add "$KANBAN_NUMBER" --owner "$KANBAN_OWNER" \
    --url "https://github.com/$repo/issues/$issue" --format json --jq .id
}

item() {
  local a="${1:-}"; shift || true
  case "$a" in
    ls) need_board; need_args 1 "$@"
      items_raw "$@" | jq -c 'del(.repo)' ;;
    exists) need_board; need_args 2 "$@"
      local all; all="$(items_raw "$1" Status)"
      jq -s -e --argjson n "$2" 'map(select(.number==$n)) | length > 0' <<<"$all" >/dev/null ;;
    add) need_board; need_args 2 "$@"
      item_add "$1" "$2" ;;
    get) need_board; need_args 3 "$@"
      items_raw "$1" "$3" | jq -r --argjson n "$2" --arg f "$3" 'select(.number==$n) | .fields[$f]' | head -1 ;;
    set) need_board; need_args 4 "$@"
      local repo="$1" issue="$2" name="$3" option="$4" p f oid it
      p="$(project_or_die)"; f="$(field_json "$p" "$name")"
      [[ -n "$f" ]] || die "the field $name does not exist"
      oid="$(jq -r --arg o "$option" '.options[]? | select(.name==$o) | .id' <<<"$f")"
      [[ -n "$oid" ]] || die "the field $name has no option $option"
      # item-add returns the existing card if the issue is already on the board.
      it="$(item_add "$repo" "$issue")"
      gh project item-edit --id "$it" --project-id "$(jq -r .id <<<"$p")" \
        --field-id "$(jq -r .id <<<"$f")" --single-select-option-id "$oid" >/dev/null ;;
    "") help_item ;;
    *) usage "unknown action: item $a" ;;
  esac
}

# =============================================================================
# Help messages: this block only holds the help texts
# =============================================================================
help_main() {
  cat <<'EOF'
Usage: factory/util/kanban.sh <entity> <action> [args]

Entities:
  board   the project itself
  field   single-select fields (Status is the board columns)
  view    views of the project
  item    the cards (issues) of the board

Environment: KANBAN_OWNER (user or organization), KANBAN_NUMBER (project number).
EOF
}
help_board() {
  cat <<'EOF'
factory/util/kanban.sh board create TITLE      create a project for KANBAN_OWNER; prints its number
factory/util/kanban.sh board exists            0 if KANBAN_NUMBER exists
factory/util/kanban.sh board url               the web address of the board
factory/util/kanban.sh board link REPO         link the board to REPO (owner/name)
factory/util/kanban.sh board is-linked REPO    0 if the board is linked to REPO
EOF
}
help_field() {
  cat <<'EOF'
factory/util/kanban.sh field ls                          the fields, "NAME<TAB>TYPE" per line
factory/util/kanban.sh field exists NAME                 0 if the field exists
factory/util/kanban.sh field create NAME OPTION...       create a single-select field
factory/util/kanban.sh field options NAME                the options of a single-select field, one per line
factory/util/kanban.sh field set-options NAME OPTION...  leave exactly these options, in this order
    OPTION is NAME or NAME:COLOR (GRAY BLUE GREEN YELLOW ORANGE RED PINK PURPLE).
    Options that already exist keep their id and description, so cards keep
    their value; they keep their color too unless a COLOR is given. New options
    without COLOR are GRAY. Options that are not in the list are deleted only if no
    card uses them; the ones in use are kept at the end.
EOF
}
help_view() {
  cat <<'EOF'
factory/util/kanban.sh view ls                                    "NAME<TAB>LAYOUT" per line
factory/util/kanban.sh view exists NAME [--layout board|table|roadmap]   0 if it exists (with that layout)
factory/util/kanban.sh view create NAME [--layout board|table|roadmap]   create a view (board by default)
factory/util/kanban.sh view rm NAME                               delete the view with that name
EOF
}
help_item() {
  cat <<'EOF'
factory/util/kanban.sh item ls REPO [FIELD...]        one JSON line per issue of REPO on the board:
                                              {"number":3,"id":"PVTI_...","fields":{"Status":"Done"}}
                                              (FIELD defaults to Status; a missing value is "")
factory/util/kanban.sh item exists REPO ISSUE         0 if the issue is on the board
factory/util/kanban.sh item add REPO ISSUE            add the issue (idempotent); prints the card id
factory/util/kanban.sh item get REPO ISSUE FIELD      the value of a field ("" if not set or not on the board)
factory/util/kanban.sh item set REPO ISSUE FIELD OPTION   set a single-select field (adds the issue if needed)
EOF
}

# All on one line: bash reads the script while running it; this way it has
# read up to the end before starting.
main "$@"; exit
