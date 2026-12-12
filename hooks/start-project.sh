#!/usr/bin/env bash
# Starts a Jig project for a code repo. It never touches the code repo.
#
#   start-project.sh <specs-name> <slug> [--mode new|existing] [--merge self|others] [--code <folder>]
#
# It adds a worktree of the named specs repo at $JIG_HOME/work/<slug>/specs on
# branch jig/<slug>, fills jig/<slug>/ there from the templates, makes
# $JIG_HOME/work/<slug>/ for transient files, and writes the registry entry.
# It does not commit: the orchestrator commits, so the hooks see it.
# Anything it cannot do inside $JIG_HOME or the specs repo, it prints as
# commands for the user and exits 1.
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
jig_root="$(dirname "$here")"
source "$here/jig-lib.sh"

fail() {
  echo "start-project: $1" >&2
  exit 1
}

command -v jq >/dev/null 2>&1 || fail "jq is not installed. Install jq."

specs="${1:-}"
slug="${2:-}"
[ -n "$specs" ] && [ -n "$slug" ] || fail "usage: start-project.sh <specs-name> <slug> [--mode new|existing] [--merge self|others] [--code <folder>]"
shift 2
mode=new
merge=self
code_dir="$PWD"
while [ $# -gt 0 ]; do
  case "$1" in
    --mode) mode="${2:-}"; shift 2 ;;
    --merge) merge="${2:-}"; shift 2 ;;
    --code) code_dir="${2:-}"; shift 2 ;;
    *) fail "unknown option: $1" ;;
  esac
done
[[ "$mode" == new || "$mode" == existing ]] || fail "--mode must be new or existing"
[[ "$merge" == self || "$merge" == others ]] || fail "--merge must be self or others"
[[ "$slug" =~ ^[a-z0-9][a-z0-9-]{0,62}$ ]] || fail "slug must be lower case letters, digits and hyphens, starting with a letter or digit: $slug"

home=$(jig_home)
config="$home/config.json"
registry="$home/projects.json"

# The code repo: a git repo with at least one commit.
code_dir=$(jig_abs "$code_dir")
code=$(git -C "$code_dir" rev-parse --show-toplevel 2>/dev/null) \
  || fail "$code_dir is not a git repository. Run:
  git -C \"$code_dir\" init -b main
  git -C \"$code_dir\" commit --allow-empty -m \"Initial commit\""
code=$(realpath -m -- "$code")
git -C "$code" rev-parse --verify --quiet HEAD >/dev/null \
  || fail "$code has no commits yet. Run:
  git -C \"$code\" commit --allow-empty -m \"Initial commit\""

# The specs repo: named in config.json, cloned, with a main branch.
[ -f "$config" ] || fail "$config does not exist. Create it from $jig_root/templates/config.json:
  mkdir -p \"$home\" && cp \"$jig_root/templates/config.json\" \"$config\"
then set each specs repo's path."
specs_repo=$(jq -r --arg n "$specs" '.specs[$n].path // empty' "$config") \
  || fail "$config is not valid JSON."
[ -n "$specs_repo" ] || fail "no specs repo named '$specs' in $config. Known: $(jq -r '.specs // {} | keys | join(", ")' "$config")"
specs_repo=$(jig_abs "$specs_repo")
git -C "$specs_repo" rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || fail "$specs_repo is not a git repository. Clone the specs repo there first, for example:
  git clone <specs repo url> \"$specs_repo\""
git -C "$specs_repo" rev-parse --verify --quiet refs/heads/main >/dev/null \
  || fail "$specs_repo has no main branch. Commit a README on main first."

# Not already registered, and the slug is free.
if [ -f "$registry" ]; then
  jq -e . "$registry" >/dev/null 2>&1 || fail "$registry is not valid JSON."
  if jq -e --arg c "$code" 'has($c)' "$registry" >/dev/null; then
    fail "$code is already registered as $(jq -r --arg c "$code" '.[$c].slug' "$registry")."
  fi
  if jq -e --arg s "$slug" 'any(.[]; .slug == $s)' "$registry" >/dev/null; then
    fail "the slug '$slug' is already used by another project in $registry."
  fi
fi
case "$code"/ in
  "$specs_repo"/*) fail "the code repo is inside the specs repo." ;;
esac

work="$home/work/$slug"
worktree="$work/specs"
branch="jig/$slug"
[ ! -e "$worktree" ] || fail "$worktree already exists. Remove it or pick another slug."

# The worktree, on the project's branch. Reuse the branch if it exists here or
# on the remote, so a project can be picked up on another machine.
mkdir -p "$work"
if git -C "$specs_repo" rev-parse --verify --quiet "refs/heads/$branch" >/dev/null; then
  git -C "$specs_repo" worktree add -q "$worktree" "$branch" || fail "git worktree add failed."
elif git -C "$specs_repo" rev-parse --verify --quiet "refs/remotes/origin/$branch" >/dev/null; then
  git -C "$specs_repo" worktree add -q -b "$branch" "$worktree" "origin/$branch" || fail "git worktree add failed."
else
  git -C "$specs_repo" worktree add -q -b "$branch" "$worktree" main || fail "git worktree add failed."
fi

project="$worktree/jig/$slug"
if [ -d "$project" ]; then
  created=false
else
  created=true
  mkdir -p "$project"
  code_repo=$(git -C "$code" remote get-url origin 2>/dev/null || basename "$code")
  version=$(jq -r '.version' "$jig_root/.claude-plugin/plugin.json")
  now=$(date -Iseconds)
  jq --arg code_repo "$code_repo" --arg mode "$mode" --arg merge "$merge" \
    '.code_repo = $code_repo | .mode = $mode | .merge = $merge' \
    "$jig_root/templates/project.json" > "$project/project.json"
  jq --arg v "v$version" --arg p "$slug" --arg at "$now" \
    '.workflow_version = $v | .project = $p | .history = [{at: $at, stage: "setup", outcome: "project started"}]' \
    "$jig_root/templates/state.json" > "$project/state.json"
  cp "$jig_root/templates/brief.md" "$project/brief.md"
fi

# The registry entry, written atomically.
tmp=$(mktemp "$home/projects.json.XXXXXX")
if [ -f "$registry" ]; then
  jq --arg c "$code" --arg s "$specs" --arg slug "$slug" --arg w "$worktree" \
    '.[$c] = {specs: $s, slug: $slug, worktree: $w}' "$registry" > "$tmp"
else
  jq -n --arg c "$code" --arg s "$specs" --arg slug "$slug" --arg w "$worktree" \
    '{($c): {specs: $s, slug: $slug, worktree: $w}}' > "$tmp"
fi
mv "$tmp" "$registry"

jq -n --arg code "$code" --arg specs "$specs" --arg branch "$branch" --arg worktree "$worktree" \
  --arg project "$project" --arg work "$work" --argjson created "$created" \
  '{code_repo: $code, specs: $specs, branch: $branch, worktree: $worktree, project_dir: $project, work_dir: $work, created: $created}'
