#!/usr/bin/env bash
set -u

project="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$project" ] || [ ! -d "$project/.workflow" ]; then
  exit 0
fi

deny() {
  echo "jig scope lock: $1" >&2
  exit 2
}

if ! command -v jq >/dev/null 2>&1; then
  deny "jq is not installed, so edits cannot be checked. Install jq."
fi

source "$(dirname "${BASH_SOURCE[0]}")/scope-lib.sh"

input=$(cat)
agent=$(jq -r '.agent_type // empty' <<<"$input")
file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")

if [ -z "$file" ] || [ -z "$agent" ]; then
  exit 0
fi

if [[ "$file" != /* ]]; then
  file="${cwd:-$project}/$file"
fi
abs=$(realpath -m -- "$file")
root=$(realpath -m -- "$project")

if [[ "$abs" != "$root"/* ]]; then
  deny "$agent may not edit files outside the project: $abs"
fi
rel="${abs#"$root"/}"

if [[ "$rel" == .workflow/* ]]; then
  deny "$agent may not edit workflow state: $rel"
fi

case "$agent" in
  jig:builder|jig:tester)
    scope_file="$project/.workflow/scope.txt"
    if [ ! -f "$scope_file" ]; then
      deny "no .workflow/scope.txt, so no segment scope is set. Stop and report this."
    fi
    if ! in_scope "$rel" "$scope_file"; then
      deny "$rel is outside this segment's scope. Do not work around this. Stop and report what you need and why."
    fi
    ;;
  jig:writer)
    if [[ "$rel" != docs/* && "$rel" != README.md && "$rel" != CHANGELOG.md ]]; then
      deny "jig:writer may only edit README.md, CHANGELOG.md and docs/. Tried: $rel"
    fi
    ;;
  jig:reviewer)
    deny "jig:reviewer is read-only."
    ;;
  jig:*)
    deny "$agent has no edit rule in scope-lock.sh, so it may not edit. Add one."
    ;;
esac

exit 0
