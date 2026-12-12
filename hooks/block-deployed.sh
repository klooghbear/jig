#!/usr/bin/env bash
set -u

source "$(dirname "${BASH_SOURCE[0]}")/jig-lib.sh"

project="${CLAUDE_PROJECT_DIR:-}"
if [ -z "$project" ] || [ ! -f "$(jig_home)/projects.json" ]; then
  exit 0
fi

deny() {
  echo "jig deployed-environment guard: $1 Write the command for the user to run, name the target environment and give the expected output." >&2
  exit 2
}

if ! command -v jq >/dev/null 2>&1; then
  echo "jig deployed-environment guard: jq is not installed, so commands cannot be checked. Install jq." >&2
  exit 2
fi

jig_lookup "$project"
case $? in
  1) exit 0 ;;
  2) deny "the Jig registry cannot be read, so commands cannot be checked." ;;
esac

cmd=$(jq -r '.tool_input.command // empty')
if [ -z "$cmd" ]; then
  exit 0
fi

matches() {
  grep -Eq -- "$1" <<<"$cmd"
}

at_start='(^|[;&|(]|\$\()[[:space:]]*(sudo[[:space:]]+)?'

if matches "${at_start}(kubectl|helm|aws|az|gcloud|ssh|scp|sftp)([[:space:]]|$)"; then
  deny "this command reaches a remote or cloud environment."
fi

if matches "${at_start}terraform([[:space:]]+-[^[:space:]]+)*[[:space:]]+(apply|destroy|import|taint|untaint|state[[:space:]]+(rm|mv|push))"; then
  deny "this Terraform command changes real infrastructure."
fi

if matches "${at_start}docker[[:space:]]+(push|login)([[:space:]]|$)"; then
  deny "this command publishes to a registry."
fi

if matches "${at_start}gh[[:space:]]+(repo[[:space:]]+delete|secret|release[[:space:]]+create|workflow[[:space:]]+run)([[:space:]]|$)"; then
  deny "this command changes the remote repository or runs a deployed workflow."
fi

if matches "${at_start}op([[:space:]]|$)"; then
  deny "agents do not read secrets from 1Password."
fi

exit 0
