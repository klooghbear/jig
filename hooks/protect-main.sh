#!/usr/bin/env bash
# Jig branch protection. Acts on git commands aimed at a registered code repo
# or at any specs checkout (a configured specs repo or a project worktree),
# whether the command reaches it from the working folder, through `cd` or
# through `git -C`.
set -u

source "$(dirname "${BASH_SOURCE[0]}")/jig-lib.sh"

deny() {
  echo "jig branch protection: $1" >&2
  exit 2
}

input=$(cat)

project="${CLAUDE_PROJECT_DIR:-}"
home=$(jig_home)
if [ ! -f "$home/projects.json" ] && [ ! -f "$home/config.json" ]; then
  exit 0
fi

if ! command -v jq >/dev/null 2>&1; then
  deny "jq is not installed, so commands cannot be checked. Install jq."
fi

cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
cwd="${cwd:-${project:-$PWD}}"
if [ -z "$cmd" ]; then
  exit 0
fi

# A repo is guarded when it is a Jig code repo or a specs checkout.
guarded() {
  local top="$1" rc
  jig_in_specs "$top" && return 0
  jig_lookup "$top"
  rc=$?
  [ "$rc" -eq 2 ] && deny "the Jig registry cannot be read, so commands cannot be checked."
  [ "$rc" -eq 0 ]
}

protected='(main|master)'
# `git`, then only global options (-C <dir>, -c <k=v>, --flags), then the subcommand.
gitsub='git(([[:space:]]+(-C|-c)[[:space:]]+("[^"]*"|'"'"'[^'"'"']*'"'"'|[^[:space:]]+))|([[:space:]]+--?[^[:space:]]+))*[[:space:]]+'
rewrites="${gitsub}"'(commit|merge|rebase|cherry-pick|revert|reset|am)([[:space:]]|$)'

part_matches() {
  grep -Eq -- "$2" <<<"$1"
}

any_guarded=false
if guarded "$(jig_top "$cwd")"; then
  any_guarded=true
fi

while IFS=$'\t' read -r dir part; do
  [ -n "$part" ] || continue
  top=$(jig_top "$dir")
  guarded "$top" || continue
  any_guarded=true

  branch=$(git -C "$top" symbolic-ref --quiet --short HEAD 2>/dev/null || true)
  on_main=false
  if [[ "$branch" == "main" || "$branch" == "master" ]]; then
    on_main=true
  fi

  if part_matches "$part" "${gitsub}push([[:space:]]|\$)"; then
    if part_matches "$part" '[[:space:]](--force|--force-with-lease|-f)([[:space:]]|=|$)'; then
      deny "force pushing is not allowed."
    fi
    if part_matches "$part" "push.*[[:space:]:]${protected}([[:space:]]|$)"; then
      deny "pushing to main is not allowed in $top. Push the branch and open a pull request."
    fi
    if [ "$on_main" = true ]; then
      deny "$top is on $branch. Switch to a feature or jig/<slug> branch first."
    fi
  fi

  if [ "$on_main" = true ] && part_matches "$part" "$rewrites"; then
    deny "$top is on $branch. Create a branch (feature/short-description, or jig/<slug> in a specs repo) before changing history."
  fi

  if part_matches "$part" "${gitsub}branch[[:space:]]+(-D|-d|--delete|-m|-M|--move)([[:space:]].*)?[[:space:]]${protected}([[:space:]]|$)"; then
    deny "deleting or renaming main is not allowed."
  fi
done < <(jig_git_targets "$cmd" "$cwd")

if [ "$any_guarded" = false ]; then
  exit 0
fi

matches() {
  grep -Eq -- "$1" <<<"$cmd"
}

if matches 'gh[[:space:]]+pr[[:space:]]+merge'; then
  deny "merging a pull request is a human decision. Ask the user to merge it."
fi

if matches "git[[:space:]]+(checkout|switch)[[:space:]]+([^[:space:]]+[[:space:]]+)*${protected}([[:space:]]|;|&|$)" \
  && { matches "$rewrites" || matches 'git[[:space:]]+push'; }; then
  deny "this command switches to main and then changes it. Work on a branch."
fi

exit 0
