#!/usr/bin/env bash
# Jig scope lock. Checks every Edit and Write in a registered code repo
# against the role making it.
set -u

source "$(dirname "${BASH_SOURCE[0]}")/jig-lib.sh"

deny() {
  echo "jig scope lock: $1" >&2
  exit 2
}

input=$(cat)
project="${CLAUDE_PROJECT_DIR:-}"
home=$(jig_home)
if [ -z "$project" ] || [ ! -f "$home/projects.json" ]; then
  exit 0
fi

if ! command -v jq >/dev/null 2>&1; then
  deny "jq is not installed, so edits cannot be checked. Install jq."
fi

jig_lookup "$project"
rc=$?
if [ "$rc" -eq 1 ]; then
  exit 0
elif [ "$rc" -ne 0 ]; then
  deny "the Jig registry cannot be read, so edits cannot be checked."
fi

source "$(dirname "${BASH_SOURCE[0]}")/scope-lib.sh"

agent=$(jq -r '.agent_type // empty' <<<"$input")
file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
if [ -z "$file" ]; then
  exit 0
fi

abs=$(jig_abs "$file" "${cwd:-$project}")
code=$(realpath -m -- "$JIG_CODE")
scope_file="$JIG_WORK/scope.txt"
who="${agent:-the main conversation}"

under() {
  [[ "$abs" == "$1" || "$abs" == "$1"/* ]]
}

in_code=false
if under "$code" && ! jig_in_specs "$abs"; then
  in_code=true
  rel="${abs#"$code"/}"
fi

case "$agent" in
  jig:builder|jig:tester)
    if jig_in_specs "$abs" || under "$JIG_WORK"; then
      deny "$agent may not edit Jig's records or work files: $abs"
    fi
    if [ "$in_code" = false ]; then
      deny "$agent may not edit files outside the code repo: $abs"
    fi
    if [ ! -f "$scope_file" ]; then
      deny "no scope file at $scope_file, so no segment scope is set. Stop and report this."
    fi
    if ! in_scope "$rel" "$scope_file"; then
      deny "$rel is outside this segment's scope. Do not work around this. Stop and report what you need and why."
    fi
    if [ "$agent" = jig:builder ]; then
      if test_scope_covers_all "$scope_file"; then
        deny "the scope file marks every file as a test file (test: *), so jig:builder can edit nothing. Stop and report this."
      fi
      if in_test_scope "$rel" "$scope_file"; then
        deny "$rel is a test file, and only jig:tester may edit tests. If a test looks wrong, do not change it. Stop and report the test and why."
      fi
    else
      if ! has_test_scope "$scope_file"; then
        deny "this segment's scope names no test paths (lines starting with test:), so jig:tester can edit nothing. Stop and report this."
      fi
      if ! in_test_scope "$rel" "$scope_file"; then
        deny "$rel is not one of this segment's test paths, and jig:tester may only edit tests. If production code needs a change, report it for the builder."
      fi
    fi
    ;;
  jig:writer)
    if [ "$in_code" = false ]; then
      deny "jig:writer may only edit documentation in the code repo. Tried: $abs"
    fi
    if [ "$JIG_MODE" = existing ]; then
      if [ ! -f "$scope_file" ] || ! in_scope "$rel" "$scope_file"; then
        deny "in an existing repo, jig:writer may only edit the files the plan lists. Tried: $rel"
      fi
    elif [[ "$rel" != docs/* && "$rel" != README.md && "$rel" != CHANGELOG.md ]]; then
      deny "jig:writer may only edit README.md, CHANGELOG.md and docs/. Tried: $rel"
    fi
    ;;
  jig:code-reviewer|jig:test-reviewer|jig:business-reviewer|jig:security-reviewer)
    deny "$agent is read-only."
    ;;
  jig:*)
    deny "$agent has no edit rule in scope-lock.sh, so it may not edit. Add one."
    ;;
  *)
    # The main conversation (grilling, the orchestrator) and any other agent.
    # While the project is active they keep to its records, so the
    # orchestrator never writes code. Parked or done projects are unlocked.
    if [ "$JIG_STATUS" != active ] || [ "$JIG_STAGE" = done ]; then
      exit 0
    fi
    # Files outside the code repo and the specs checkouts (scratch files,
    # memory, $JIG_HOME) are not Jig's to lock.
    if [ "$in_code" = false ] && { ! jig_in_specs "$abs" || under "$JIG_PROJECT"; }; then
      exit 0
    fi
    deny "$who may not edit the code repo or other specs while this project is active; its records are in $JIG_PROJECT. Tried: $abs. Code is written by jig:builder and jig:tester. To work on the repo outside Jig, park the project first."
    ;;
esac

exit 0
