#!/usr/bin/env bash
# Prints where a Jig project's records live, as JSON, so skills never work
# out paths by hand. Exit 0: registered. Exit 1: not a Jig project. Exit 2:
# the registry cannot be read.
#
#   where.sh [folder]     folder defaults to the current one
set -u

source "$(dirname "${BASH_SOURCE[0]}")/jig-lib.sh"

dir="${1:-$PWD}"

if ! command -v jq >/dev/null 2>&1; then
  echo "where: jq is not installed. Install jq." >&2
  exit 2
fi

jig_lookup "$dir"
rc=$?
if [ "$rc" -eq 1 ]; then
  echo "where: $(jig_top "$dir") is not registered in $(jig_home)/projects.json" >&2
  exit 1
elif [ "$rc" -ne 0 ]; then
  echo "where: could not read $(jig_home)/projects.json" >&2
  exit 2
fi

# The committed code_repo is the origin URL, or the folder name when there is
# no remote. Compare it with the code repo as it is on this machine.
actual=$(git -C "$JIG_CODE" remote get-url origin 2>/dev/null || basename "$JIG_CODE")
expected=$(jq -r '.code_repo // empty' "$JIG_PROJECT/project.json" 2>/dev/null)

worktree_ok=false
branch=""
uncommitted="[]"
unpushed=null
if git -C "$JIG_WORKTREE" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  worktree_ok=true
  branch=$(git -C "$JIG_WORKTREE" symbolic-ref --quiet --short HEAD 2>/dev/null || true)
  uncommitted=$(git -C "$JIG_WORKTREE" status --porcelain=v1 --untracked-files=all -- "jig/$JIG_SLUG" \
    | cut -c4- | jq -R . | jq -s -c .)
  if git -C "$JIG_WORKTREE" rev-parse --verify --quiet '@{u}' >/dev/null 2>&1; then
    unpushed=$(git -C "$JIG_WORKTREE" rev-list --count '@{u}..HEAD')
  fi
fi

jq -n \
  --arg code "$JIG_CODE" \
  --arg specs "$JIG_SPECS" \
  --arg specs_repo "$JIG_SPECS_REPO" \
  --arg slug "$JIG_SLUG" \
  --arg worktree "$JIG_WORKTREE" \
  --arg project "$JIG_PROJECT" \
  --arg work "$JIG_WORK" \
  --arg status "$JIG_STATUS" \
  --arg mode "$JIG_MODE" \
  --arg branch "$branch" \
  --arg expected "$expected" \
  --arg actual "$actual" \
  --argjson worktree_ok "$worktree_ok" \
  --argjson uncommitted "$uncommitted" \
  --argjson unpushed "$unpushed" \
  '{
    code_repo: $code,
    specs: $specs,
    specs_repo: $specs_repo,
    slug: $slug,
    worktree: $worktree,
    worktree_ok: $worktree_ok,
    branch: $branch,
    expected_branch: ("jig/" + $slug),
    project_dir: $project,
    work_dir: $work,
    status: $status,
    mode: $mode,
    code_repo_recorded: $expected,
    code_repo_actual: $actual,
    code_repo_match: ($expected == $actual),
    uncommitted: $uncommitted,
    unpushed: $unpushed
  }'
