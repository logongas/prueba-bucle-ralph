#!/usr/bin/env bash
# Low-level actions on the issues of a GitHub repository (not Projects: that is
# factory/util/kanban.sh). Knows nothing about the project that uses it.
# Usage: <entity> <action> [args]. Run it without arguments for help.
#
# The repository is the one of the current directory, or GH_REPO=owner/name
# (gh reads it). Uses the gh session.
#
# Exit codes: 0 ok (or "yes" for can-write), 1 "no" for can-write, 2 wrong
# usage, any other value an error. Data goes to stdout, errors to stderr.
set -euo pipefail
shopt -s inherit_errexit

prog="factory/util/github.sh"

main() {
  local entity="${1:-}"; shift || true
  case "$entity" in
    repo|issue|comment|label|user) "$entity" "$@" ;;
    ""|-h|--help|help) help_main ;;
    *) usage "unknown entity: $entity" ;;
  esac
}

usage() { echo "$prog: $*" >&2; echo "Run '$prog' for help." >&2; exit 2; }
die() { echo "$prog: $*" >&2; exit 3; }
need_args() { local n="$1"; shift; (( $# >= n )) || usage "missing arguments"; }
need_number() { [[ "${1:-}" =~ ^[0-9]+$ ]] || usage "not an issue number: ${1:-}"; }

# --- repo --------------------------------------------------------------------
repo() {
  local a="${1:-}"; shift || true
  case "$a" in
    owner) gh repo view --json owner --jq .owner.login ;;
    name) gh repo view --json name --jq .name ;;
    "") help_repo ;;
    *) usage "unknown action: repo $a" ;;
  esac
}

# --- issue -------------------------------------------------------------------
issue() {
  local a="${1:-}"; shift || true
  case "$a" in
    ls)
      local state=open label=()
      while (( $# )); do
        case "$1" in
          --state) [[ "${2:-}" =~ ^(open|closed|all)$ ]] || usage "--state is open, closed or all"; state="$2"; shift 2 ;;
          --label) [[ -n "${2:-}" ]] || usage "--label needs a value"; label=(--label "$2"); shift 2 ;;
          *) usage "unknown argument: $1" ;;
        esac
      done
      local out; out="$(gh issue list --state "$state" "${label[@]}" --limit 1000 \
        --json number,author --jq '.[] | "\(.number) \(.author.login)"')" || die "cannot list the issues"
      [[ -z "$out" ]] || sort -n <<<"$out" ;;
    title) need_number "${1:-}"
      gh issue view "$1" --json title --jq .title ;;
    state) need_number "${1:-}"
      gh issue view "$1" --json state --jq .state ;;
    blockers) need_number "${1:-}"
      gh api "repos/{owner}/{repo}/issues/$1" --jq '.issue_dependencies_summary.blocked_by // 0' ;;
    status) need_number "${1:-}"
      gh api "repos/{owner}/{repo}/issues/$1" --jq '.status.name // ""' ;;
    set-status) need_number "${1:-}"; need_args 2 "$@"
      issue_set_status "$@" ;;
    close) need_number "${1:-}"
      local n="$1" reason=completed; shift
      if [[ "${1:-}" == --not-planned ]]; then reason="not planned"; shift; fi
      if [[ -n "${1:-}" ]]; then gh issue close "$n" -r "$reason" -c "$1" >/dev/null
      else gh issue close "$n" -r "$reason" >/dev/null; fi ;;
    "") help_issue ;;
    *) usage "unknown action: issue $a" ;;
  esac
}

# The issue status (Backlog, Todo, In progress...) is set by its node id, which
# is different in every repository: GraphQL gives both ids in one query.
# shellcheck disable=SC2016  # los $ de las comillas simples son variables de GraphQL, no de bash
issue_set_status() {
  local r iid sid
  r="$(gh api graphql -F owner='{owner}' -F name='{repo}' -F n="$1" -f query='
      query($owner:String!,$name:String!,$n:Int!){ repository(owner:$owner,name:$name){
        issue(number:$n){ id status{ name } } planningStatuses(first:50){ nodes{ id name } } } }' \
    --jq '.data.repository')" || die "cannot read the statuses of issue $1"
  iid="$(jq -r '.issue.id // empty' <<<"$r")"
  [[ -n "$iid" ]] || die "issue $1 does not exist"
  [[ "$(jq -r '.issue.status.name // ""' <<<"$r")" != "$2" ]] || return 0
  sid="$(jq -r --arg s "$2" '.planningStatuses.nodes[] | select(.name == $s) | .id' <<<"$r" | head -1)"
  [[ -n "$sid" ]] || die "the repository has no issue status called $2"
  gh api graphql -f i="$iid" -f s="$sid" -f query='mutation($i:ID!,$s:ID!){
      setIssueStatus(input:{issueId:$i, statusId:$s}){ clientMutationId } }' >/dev/null \
    || die "cannot set the status of issue $1"
}

# --- comment -----------------------------------------------------------------
comment() {
  local a="${1:-}"; shift || true
  case "$a" in
    add) need_number "${1:-}"
      local body; body="$(cat)"
      [[ -n "$body" ]] || usage "the comment is empty (it is read from stdin)"
      gh issue comment "$1" --body-file - <<<"$body" >/dev/null ;;
    ls) need_number "${1:-}"
      local n="$1" author="" prefix=""; shift
      while (( $# )); do
        case "$1" in
          --author) [[ -n "${2:-}" ]] || usage "--author needs a value"; author="$2"; shift 2 ;;
          --prefix) [[ -n "${2:-}" ]] || usage "--prefix needs a value"; prefix="$2"; shift 2 ;;
          *) usage "unknown argument: $1" ;;
        esac
      done
      gh api "repos/{owner}/{repo}/issues/$n/comments" --paginate --jq '.[]' \
        | jq -c --arg a "$author" --arg p "$prefix" \
            'select(($a == "" or .user.login == $a) and (.body | startswith($p)))
             | {id: .node_id, num: .id, url: .html_url, date: .created_at, author: .user.login, body}' ;;
    edit) [[ "${1:-}" =~ ^[0-9]+$ ]] || usage "not a comment number: ${1:-}"
      local body; body="$(cat)"
      [[ -n "$body" ]] || usage "the comment is empty (it is read from stdin)"
      gh api -X PATCH "repos/{owner}/{repo}/issues/comments/$1" -F body=@- <<<"$body" >/dev/null ;;
    editors) [[ -n "${1:-}" ]] || usage "missing the comment id"
      # Every saved version of the comment (the original one too, once it has
      # been edited). A deleted account has no login: it comes out as "ghost".
      # shellcheck disable=SC2016  # los $ de las comillas simples son variables de GraphQL, no de bash
      gh api graphql -f id="$1" -f query='query($id: ID!) { node(id: $id) {
          ... on IssueComment { userContentEdits(first: 100) { nodes { editor { login } } } } } }' \
        --jq '.data.node.userContentEdits.nodes[] | .editor.login // "ghost"' | sort -u ;;
    "") help_comment ;;
    *) usage "unknown action: comment $a" ;;
  esac
}

# --- label -------------------------------------------------------------------
label() {
  local a="${1:-}"; shift || true
  case "$a" in
    create) need_args 3 "$@"
      gh label create "$1" --color "$2" --description "$3" --force >/dev/null ;;
    add) need_number "${1:-}"; need_args 2 "$@"
      gh issue edit "$1" --add-label "$2" >/dev/null ;;
    rm) need_number "${1:-}"; need_args 2 "$@"
      gh issue edit "$1" --remove-label "$2" >/dev/null ;;
    "") help_label ;;
    *) usage "unknown action: label $a" ;;
  esac
}

# --- user --------------------------------------------------------------------
user() {
  local a="${1:-}"; shift || true
  case "$a" in
    can-write) need_args 1 "$@"
      local p; p="$(gh api "repos/{owner}/{repo}/collaborators/$1/permission" --jq .permission 2>/dev/null || true)"
      [[ "$p" == admin || "$p" == write ]] ;;
    "") help_user ;;
    *) usage "unknown action: user $a" ;;
  esac
}

# =============================================================================
# Help messages: this block only holds the help texts
# =============================================================================
help_main() {
  cat <<'EOF'
Usage: factory/util/github.sh <entity> <action> [args]

Entities:
  repo      the repository
  issue     its issues
  comment   the comments of an issue
  label     labels
  user      people and their permissions

Repository: the one of the current directory, or GH_REPO=owner/name.
EOF
}
help_repo() {
  cat <<'EOF'
factory/util/github.sh repo owner      the login of the owner
factory/util/github.sh repo name       the name, without the owner
EOF
}
help_issue() {
  cat <<'EOF'
factory/util/github.sh issue ls [--state open|closed|all] [--label LABEL]
                                     "NUMBER AUTHOR" per line, from oldest to newest (open by default)
factory/util/github.sh issue title N         the title
factory/util/github.sh issue state N         OPEN or CLOSED
factory/util/github.sh issue blockers N      how many open issues block it (GitHub dependencies)
factory/util/github.sh issue status N        its issue status (Backlog, Todo, In progress, In review,
                                             Done, Not planned, Duplicate); "" if it has none
factory/util/github.sh issue set-status N STATUS
                                             set the issue status by name (nothing if it already
                                             has it). A closed status closes the issue and an open
                                             one reopens it
factory/util/github.sh issue close N [--not-planned] [COMMENT]
                                             close it as completed (or not planned), with an
                                             optional comment
EOF
}
help_comment() {
  cat <<'EOF'
factory/util/github.sh comment add N                     add a comment; the body is read from stdin
factory/util/github.sh comment ls N [--author LOGIN] [--prefix TEXT]
                                                 one JSON line per comment, oldest first:
                                                 {"id":"...","num":N,"url":"...","date":"...","author":"...","body":"..."}
                                                 (id is the node id; num, the numeric id)
factory/util/github.sh comment edit NUM                  replace the body of the comment with numeric id
                                                 NUM (the "num" of comment ls); read from stdin
factory/util/github.sh comment editors ID                the logins that have edited the comment with
                                                 node id ID (the "id" of comment ls), one per
                                                 line; nothing if it has never been edited
EOF
}
help_label() {
  cat <<'EOF'
factory/util/github.sh label create NAME COLOR DESCRIPTION   create it, or update it if it exists
factory/util/github.sh label add N NAME                      put the label on issue N
factory/util/github.sh label rm N NAME                       take it off (nothing if it does not have it)
EOF
}
help_user() {
  cat <<'EOF'
factory/util/github.sh user can-write LOGIN    0 if LOGIN has write or admin permission on the repository
EOF
}

# All on one line: bash reads the script while running it; this way it has
# read up to the end before starting.
main "$@"; exit
