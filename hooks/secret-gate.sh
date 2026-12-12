#!/usr/bin/env bash
# Jig secret gate. Scans for secrets with gitleaks before Claude runs a
# git commit, a git push or gh pr create. It acts in every repo, not only Jig
# projects, and it refuses when it cannot scan.
set -u

deny() {
  echo "jig secret gate: $1" >&2
  exit 2
}

input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  deny "jq is not installed, so commands cannot be checked. Install jq."
fi

cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")
cwd="${cwd:-${CLAUDE_PROJECT_DIR:-$PWD}}"
if [ -z "$cmd" ]; then
  exit 0
fi

matches() {
  grep -Eq -- "$1" <<<"$cmd"
}

# Over-matching is safe: a false match only costs a scan.
commits=false
pushes=false
if matches '(^|[^[:alnum:]_-])git([[:space:]][^;&|]*)?[[:space:]]commit([[:space:]]|$|;|&|\|)'; then
  commits=true
fi
if matches '(^|[^[:alnum:]_-])git([[:space:]][^;&|]*)?[[:space:]]push([[:space:]]|$|;|&|\|)' \
  || matches '(^|[^[:alnum:]_-])gh[[:space:]]+(pr[[:space:]]+create|repo[[:space:]]+create[^;&|]*--push)'; then
  pushes=true
fi
if [ "$commits" = false ] && [ "$pushes" = false ]; then
  exit 0
fi

if ! command -v gitleaks >/dev/null 2>&1; then
  deny "gitleaks is not installed, so this cannot be scanned for secrets. Ask the user to install gitleaks."
fi

# Work out which repos the command touches: the working folder, plus any
# `git -C <dir>` and `cd <dir>` targets.
candidates=("$cwd")
while IFS= read -r d; do
  [ -n "$d" ] && candidates+=("$d")
done < <(grep -Eo -- '(-C|cd)[[:space:]]+("[^"]+"|'"'"'[^'"'"']+'"'"'|[^[:space:];&|]+)' <<<"$cmd" \
  | sed -E 's/^(-C|cd)[[:space:]]+//; s/^"(.*)"$/\1/; s/^'"'"'(.*)'"'"'$/\1/')

repos=()
for d in "${candidates[@]}"; do
  d="${d/#\~/$HOME}"
  [[ "$d" != /* ]] && d="$cwd/$d"
  top=$(git -C "$d" rev-parse --show-toplevel 2>/dev/null) || continue
  seen=false
  for r in "${repos[@]+"${repos[@]}"}"; do
    [ "$r" = "$top" ] && seen=true
  done
  [ "$seen" = false ] && repos+=("$top")
done
if [ "${#repos[@]}" -eq 0 ]; then
  exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

found=""
scan_n=0

# Runs one gitleaks scan. Exit 0 is clean, 1 is a leak, anything else is an
# error, and an error refuses too.
scan() {
  local repo="$1"; shift
  scan_n=$((scan_n + 1))
  local report="$work/report-$scan_n.json"
  local cfg=()
  if [ ! -f "$repo/.gitleaks.toml" ] && [ -f "$HOME/.jig/gitleaks.toml" ]; then
    cfg=(--config "$HOME/.jig/gitleaks.toml")
  fi
  ( cd "$repo" && gitleaks "$@" "${cfg[@]+"${cfg[@]}"}" --redact --no-banner --log-level error \
      --report-format json --report-path "$report" --exit-code 1 ) >/dev/null 2>"$work/err-$scan_n"
  local rc=$?
  if [ "$rc" -eq 1 ]; then
    found+=$(jq -r --arg repo "$repo" \
      '.[] | "  \($repo)/\(.File | sub("^.*/untracked-[0-9]+/"; "")):\(.StartLine)  \(.RuleID)\(if .Commit != "" then "  commit \(.Commit[0:8])" else "" end)"' \
      "$report" 2>/dev/null)$'\n'
  elif [ "$rc" -ne 0 ]; then
    deny "gitleaks failed in $repo (exit $rc), so nothing was scanned: $(head -c 300 "$work/err-$scan_n")"
  fi
}

for repo in "${repos[@]}"; do
  if [ "$commits" = true ]; then
    # What is staged, what is changed but not staged (covers `git add` or
    # `commit -a` in the same command), and new files not yet tracked.
    scan "$repo" git --pre-commit --staged .
    scan "$repo" git --pre-commit .
    untracked="$work/untracked-$scan_n"
    mkdir -p "$untracked"
    if (cd "$repo" && git ls-files -o --exclude-standard -z | xargs -0 -r cp --parents -t "$untracked" 2>/dev/null); then
      if [ -n "$(ls -A "$untracked")" ]; then
        scan "$repo" dir "$untracked"
      fi
    else
      deny "could not read the untracked files in $repo to scan them."
    fi
  fi
  if [ "$pushes" = true ]; then
    # Every local commit that is not yet on any remote.
    if git -C "$repo" rev-parse --verify --quiet HEAD >/dev/null; then
      scan "$repo" git --log-opts="--all --not --remotes" .
    fi
  fi
done

if [ -n "${found//[$'\n']/}" ]; then
  deny "possible secrets found, so this was blocked. Values are redacted:
$found
Do not work around this. Tell the user what was found and where. Remove the secret from the files (and from history if it was committed), and treat a real one as exposed: it needs rotating. Only the user can decide that a finding is a false positive and allowlist it in .gitleaks.toml."
fi

exit 0
