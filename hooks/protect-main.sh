#!/usr/bin/env bash
set -u

project="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$project" ] || [ ! -d "$project/.workflow" ]; then
  exit 0
fi

deny() {
  echo "jig branch protection: $1" >&2
  exit 2
}

if ! command -v jq >/dev/null 2>&1; then
  deny "jq is not installed, so commands cannot be checked. Install jq."
fi

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
if [ -z "$cmd" ]; then
  exit 0
fi

matches() {
  grep -Eq -- "$1" <<<"$cmd"
}

branch=$(git -C "${cwd:-$project}" symbolic-ref --quiet --short HEAD 2>/dev/null || true)
on_main=false
if [[ "$branch" == "main" || "$branch" == "master" ]]; then
  on_main=true
fi

protected='(main|master)'
rewrites='git[[:space:]]+(commit|merge|rebase|cherry-pick|revert|reset|am)([[:space:]]|$)'

if matches 'gh[[:space:]]+pr[[:space:]]+merge'; then
  deny "merging a pull request is a human decision. Ask the user to merge it."
fi

if matches 'git[[:space:]]+push'; then
  if matches 'git[[:space:]]+push[^;&|]*[[:space:]](--force|--force-with-lease|-f)([[:space:]]|=|$)'; then
    deny "force pushing is not allowed."
  fi
  if matches "git[[:space:]]+push[^;&|]*[[:space:]:]${protected}([[:space:]]|$)"; then
    deny "pushing to main is not allowed. Push the feature branch and open a pull request."
  fi
  if [ "$on_main" = true ]; then
    deny "the current branch is $branch. Create a feature branch (feature/short-description) first."
  fi
fi

if [ "$on_main" = true ] && matches "$rewrites"; then
  deny "the current branch is $branch. Create a feature branch (feature/short-description) before changing history."
fi

if matches "git[[:space:]]+(checkout|switch)[[:space:]]+([^[:space:]]+[[:space:]]+)*${protected}([[:space:]]|;|&|$)" && { matches "$rewrites" || matches 'git[[:space:]]+push'; }; then
  deny "this command switches to main and then changes it. Work on a feature branch."
fi

if matches "git[[:space:]]+branch[[:space:]]+(-D|-d|--delete|-m|-M|--move)[^;&|]*${protected}([[:space:]]|$)"; then
  deny "deleting or renaming main is not allowed."
fi

exit 0
