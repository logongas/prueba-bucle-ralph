#!/usr/bin/env bash
# Low-level actions on Docker Sandboxes (sbx) that hold a clone of a git
# repository. Knows nothing about the project that uses it.
# Usage: <entity> <action> [args]. Run it without arguments for help.
#
# Things learned the hard way, and handled here:
# - A timeout on the host does not kill what runs inside the sandbox: the
#   timeout goes inside ("sandbox exec --timeout").
# - With --clone, the sandbox has its own clone at the same path as the host
#   workspace, and the host repository is mounted at /run/sandbox/source: a
#   local branch of the host is fetched from there, without going through the
#   remote ("repo pull-branch").
# - When sbx is updated, the next command asks on the terminal whether to restart
#   the daemon. Run from a script with stderr hidden, the question is not seen
#   and the script waits forever. sbx never gets the terminal as stdin: without
#   one it fails with "try: sbx daemon restart" instead of asking.
#
# Exit codes: 0 ok (or "yes" for exists/is-clean), 1 "no" for exists/is-clean,
# 2 wrong usage, any other value an error ("sandbox exec" returns the exit code
# of the command, and 124 if the time ran out). Data goes to stdout, errors to stderr.
set -euo pipefail
shopt -s inherit_errexit

prog="factory/util/sandbox.sh"
SOURCE=/run/sandbox/source   # the host repository, inside a sandbox created with --clone
MARGIN=300                   # seconds the host waits beyond --timeout before giving up

main() {
  local entity="${1:-}"; shift || true
  case "$entity" in
    template|sandbox|network|repo|daemon) "$entity" "$@" ;;
    ""|-h|--help|help) help_main ;;
    *) usage "unknown entity: $entity" ;;
  esac
}

usage() { echo "$prog: $*" >&2; echo "Run '$prog' for help." >&2; exit 2; }
die() { echo "$prog: $*" >&2; exit 3; }
need_args() { local n="$1"; shift; (( $# >= n )) || usage "missing arguments"; }

# sbx without the terminal as stdin (see above). A pipe or a file is kept.
sbx() { if [[ -t 0 ]]; then command sbx "$@" </dev/null; else command sbx "$@"; fi; }

exists() {
  local names; names="$(sbx ls -q 2>&1)" || die "sbx ls fails: $names"
  grep -cx -- "$1" <<<"$names" >/dev/null
}
need_sandbox() { exists "$1" || die "the sandbox $1 does not exist"; }

# The folder of the clone inside the sandbox (the same as the host workspace).
workdir() {
  local d
  d="$(sbx ls --json | jq -r --arg n "$1" '.[] | select(.name==$n) | .workspaces[0] // empty')" \
    || die "sbx ls fails"
  [[ -n "$d" ]] || die "the sandbox $1 does not exist or has no workspace"
  echo "$d"
}

# Runs a bash script in the clone's folder; extra arguments are $1, $2...
in_repo() {
  local name="$1" script="$2"; shift 2
  sbx exec -w "$(workdir "$name")" "$name" bash -c "$script" bash "$@"
}

# --- template ----------------------------------------------------------------
template() {
  local a="${1:-}"; shift || true
  case "$a" in
    ls) sbx template ls -q ;;
    exists) need_args 1 "$@"
      local all; all="$(sbx template ls -q 2>&1)" || die "sbx template ls fails: $all"
      awk -v t="$1" '$0==t || substr($0, length($0)-length(t)) == "/" t {f=1} END {exit !f}' <<<"$all" ;;
    build)
      local fresh=()
      if [[ "${1:-}" == --fresh ]]; then fresh=(--pull --no-cache); shift; fi
      need_args 2 "$@"
      local dir="$1" name="$2"
      [[ -d "$dir" ]] || die "$dir is not a folder"
      # Global, not local: the EXIT trap runs after the function has returned.
      BUILD_TAR="$(mktemp --suffix=.tar)"; trap 'rm -f "$BUILD_TAR"' EXIT
      docker build "${fresh[@]}" -t "$name" "$dir"
      docker image save "$name" -o "$BUILD_TAR"
      sbx template load "$BUILD_TAR" ;;
    "") help_template ;;
    *) usage "unknown action: template $a" ;;
  esac
}

# --- sandbox -----------------------------------------------------------------
sandbox() {
  local a="${1:-}"; shift || true
  case "$a" in
    ls)
      local ws="" all
      if [[ "${1:-}" == --workspace ]]; then
        [[ $# -ge 2 ]] || usage "--workspace needs a folder"
        ws="$(realpath -m "$2")"; shift 2
      fi
      if [[ -z "$ws" ]]; then
        all="$(sbx ls -q 2>&1)" || die "sbx ls fails: $all"
      else
        all="$(sbx ls --json 2>&1)" || die "sbx ls fails: $all"
        all="$(jq -r --arg w "$ws" '.[] | select((.workspaces[0] // "") == $w) | .name' <<<"$all")" \
          || die "sbx ls --json gives something unexpected"
      fi
      grep -- "^${1:-}" <<<"$all" || true ;;
    exists) need_args 1 "$@"
      exists "$1" ;;
    create)
      local agent=claude
      if [[ "${1:-}" == --agent ]]; then [[ $# -ge 2 ]] || usage "--agent needs a value"; agent="$2"; shift 2; fi
      need_args 2 "$@"
      local name="$1" tpl="$2" dir="${3:-.}"
      exists "$name" && return 0
      sbx --no-input create --clone --name "$name" -t "$tpl" --pull never --no-progress "$agent" "$dir" >/dev/null ;;
    rm) need_args 1 "$@"
      # Its network rules stay in sbx after removing it: they are removed first.
      network clear "$1"
      # sbx always warns that commits inside a clone are lost: only shown if it fails.
      if exists "$1"; then
        local out; out="$(sbx rm --force "$1" 2>&1)" || { echo "$out" >&2; die "cannot remove $1"; }
      fi ;;
    stop) need_args 1 "$@"
      if exists "$1"; then sbx stop "$1" >/dev/null 2>&1 || true; fi ;;
    exec)
      local limit=""
      if [[ "${1:-}" == --timeout ]]; then
        [[ "${2:-}" =~ ^[0-9]+$ ]] || usage "--timeout needs a number of seconds"; limit="$2"; shift 2
      fi
      need_args 2 "$@"
      local name="$1"; shift
      local dir rc=0; dir="$(workdir "$name")"
      if [[ -z "$limit" ]]; then
        sbx exec -w "$dir" "$name" "$@" || rc=$?
      else
        # timeout runs sbx in a background process group: if it reads from the
        # terminal it gets SIGTTIN and stays stopped forever. A terminal cannot be
        # read from there anyway, so it gets /dev/null instead (a pipe is kept).
        # -k: sbx catches SIGTERM, so SIGKILL if it does not end.
        # 137 is a timeout only if the host limit has passed: CMD killed with
        # SIGKILL inside the sandbox also gives 137.
        if [[ -t 0 ]]; then exec 3</dev/null; else exec 3<&0; fi
        local start=$SECONDS
        timeout -k 60 "$((limit + MARGIN))" sbx exec -w "$dir" "$name" timeout "$limit" "$@" <&3 || rc=$?
        exec 3<&-
        if (( rc == 137 && SECONDS - start >= limit + MARGIN )); then rc=124; fi
        if (( rc == 124 )); then sbx stop "$name" >/dev/null 2>&1 || true; fi
      fi
      return "$rc" ;;
    "") help_sandbox ;;
    *) usage "unknown action: sandbox $a" ;;
  esac
}

# --- network -----------------------------------------------------------------
# Only the rules added for one sandbox (sbx policy allow ... --sandbox NAME):
# the global ones and those of a kit (not editable) are not touched. They do not depend on the
# sandbox existing, and sbx keeps them after removing it ("sandbox rm" clears them).

# The rules added for sandbox $1 (editable, scoped to it), as JSON objects, one per line.
local_rules() {
  local out
  out="$(sbx policy ls "$1" --json 2>&1)" || die "sbx policy ls fails: $out"
  jq -c --arg s "sandbox:$1" '.rules[]? | select(.applies_to == $s and .resource_type == "network" and .editable == true)' <<<"$out" \
    || die "sbx policy ls --json gives something unexpected"
}

network() {
  local a="${1:-}"; shift || true
  case "$a" in
    ls) need_args 1 "$@"
      local_rules "$1" | jq -r 'select(.decision == "allow") | .resources[]' ;;
    allow) need_args 2 "$@"
      local name="$1" have h out; shift
      have="$(network ls "$name")"
      for h in "$@"; do
        grep -qxF -- "$h" <<<"$have" && continue
        out="$(sbx policy allow network --sandbox "$name" "$h" 2>&1)" || die "cannot allow $h in $name: $out"
      done ;;
    clear) need_args 1 "$@"
      local id out
      # --force only skips the "are you sure?" prompt (sbx >= 0.55 asks it, and without a
      # terminal it fails): the rules are already picked one by one, by ID, from local_rules.
      for id in $(local_rules "$1" | jq -r '.id'); do
        out="$(sbx policy rm network --force --sandbox "$1" --id "$id" 2>&1)" || die "cannot remove the rule $id of $1: $out"
      done ;;
    "") help_network ;;
    *) usage "unknown action: network $a" ;;
  esac
}

# --- daemon ------------------------------------------------------------------
# After an update of sbx, the daemon keeps the old version until it is restarted,
# and every command fails until then (see "sbx without the terminal" above).
daemon() {
  local a="${1:-}"; shift || true
  case "$a" in
    check)
      local out; out="$(sbx --no-input ls -q 2>&1)" && return 0
      grep -qi 'needs to restart\|sbx daemon restart' <<<"$out" && return 1
      die "sbx fails: $out" ;;
    ensure)
      local rc=0; daemon check || rc=$?
      (( rc == 0 )) && return 0
      local out; out="$(sbx --no-input daemon restart 2>&1)" || die "sbx daemon restart fails: $out"
      daemon check || die "the sbx daemon still needs a restart after restarting it"
      echo "restarted" ;;
    "") help_daemon ;;
    *) usage "unknown action: daemon $a" ;;
  esac
}

# --- repo --------------------------------------------------------------------
# shellcheck disable=SC2016  # los $ de las comillas simples se expanden dentro del sandbox, no aquí
repo() {
  local a="${1:-}"; shift || true
  case "$a" in
    identity) need_args 3 "$@"; need_sandbox "$1"
      in_repo "$1" 'git config --global user.name "$1" && git config --global user.email "$2"' "$2" "$3" ;;
    pull-branch) need_args 2 "$@"; need_sandbox "$1"
      in_repo "$1" 'git fetch -q "$1" "$2" \
        && { git switch -q "$2" 2>/dev/null || git switch -q -c "$2" FETCH_HEAD; } \
        && git merge -q --ff-only FETCH_HEAD' "$SOURCE" "$2" ;;
    checkout-branch) need_args 3 "$@"; need_sandbox "$1"
      in_repo "$1" 'git fetch -q "$1" "$2" && git switch -q -C "$3" FETCH_HEAD' "$SOURCE" "$2" "$3" ;;
    push) need_args 2 "$@"; need_sandbox "$1"
      in_repo "$1" 'out="$(git push -q origin "$1" 2>&1)"; rc=$?
        printf "%s\n" "$out" | grep -v "^remote:" | grep -v "^$" >&2; exit $rc' "$2" ;;
    is-clean) need_args 1 "$@"; need_sandbox "$1"
      local st; st="$(in_repo "$1" 'git status --porcelain')" || die "cannot read git status in $1"
      [[ -z "$st" ]] ;;
    "") help_repo ;;
    *) usage "unknown action: repo $a" ;;
  esac
}

# =============================================================================
# Help messages: this block only holds the help texts
# =============================================================================
help_main() {
  cat <<'EOF'
Usage: factory/util/sandbox.sh <entity> <action> [args]

Entities:
  template   the images sandboxes are created from
  sandbox    the sandboxes themselves
  network    the hosts a sandbox can reach
  repo       the git clone inside a sandbox
  daemon     the sbx daemon
EOF
}
help_template() {
  cat <<'EOF'
factory/util/sandbox.sh template ls               the loaded templates, one per line
factory/util/sandbox.sh template exists NAME      0 if loaded (NAME with or without registry, e.g. my-tpl:v1)
factory/util/sandbox.sh template build [--fresh] DIR NAME
                                                  docker build of DIR as NAME, and load it into sbx.
                                                  With --fresh, without cache and pulling the base
                                                  image again (everything at its latest version)
EOF
}
help_sandbox() {
  cat <<'EOF'
factory/util/sandbox.sh sandbox ls [--workspace DIR] [PREFIX]   the sandboxes (whose name starts with PREFIX), one per line.
                                                        With --workspace, only those created on the folder DIR
factory/util/sandbox.sh sandbox exists NAME                     0 if it exists
factory/util/sandbox.sh sandbox create [--agent AGENT] NAME TEMPLATE [DIR]
                                                        create it with its own clone of the git repository
                                                        in DIR (default: the current directory); idempotent.
                                                        AGENT defaults to claude
factory/util/sandbox.sh sandbox rm NAME                         remove it (nothing if it does not exist), and
                                                        its network rules
factory/util/sandbox.sh sandbox stop NAME                       stop it (nothing if it does not exist)
factory/util/sandbox.sh sandbox exec [--timeout SECONDS] NAME CMD [ARG...]
                                                        run CMD in the clone's folder, with the sandbox's
                                                        stdin, stdout and stderr. With --timeout, the
                                                        limit is applied inside the sandbox; if it runs
                                                        out, the sandbox is stopped and the exit code is 124
EOF
}
help_network() {
  cat <<'EOF'
Only the rules added for one sandbox; sbx also applies its global rules and
those of the agent's kit. A HOST is what "sbx policy allow network" takes:
example.com, *.example.com, example.com:443... "**" is the whole internet.

factory/util/sandbox.sh network ls NAME             the hosts allowed for NAME, one per line
factory/util/sandbox.sh network allow NAME HOST...  allow them for NAME (those it already has are skipped)
factory/util/sandbox.sh network clear NAME          remove all the rules of NAME
EOF
}
help_daemon() {
  cat <<'EOF'
factory/util/sandbox.sh daemon check    0 if the daemon works, 1 if it needs a restart (sbx was updated)
factory/util/sandbox.sh daemon ensure   restart the daemon if it needs it (it stops all running sandboxes);
                                        prints "restarted" if it did
EOF
}
help_repo() {
  cat <<'EOF'
factory/util/sandbox.sh repo identity NAME USER EMAIL            git user.name and user.email (global) in the sandbox
factory/util/sandbox.sh repo pull-branch NAME BRANCH             bring the host's local BRANCH: switch to it (creating it
                                                         if needed) and fast-forward
factory/util/sandbox.sh repo checkout-branch NAME BRANCH LOCAL   bring the host's local BRANCH as LOCAL, discarding
                                                         whatever LOCAL had (for a fresh copy)
factory/util/sandbox.sh repo push NAME BRANCH                    git push origin BRANCH from the sandbox (never --force);
                                                         the "remote:" lines are left out
factory/util/sandbox.sh repo is-clean NAME                       0 if the clone has no uncommitted changes
EOF
}

# All on one line: bash reads the script while running it; this way it has
# read up to the end before starting.
main "$@"; exit
