#!/usr/bin/env bash
set -u

base="${1:-main}"

root=$(git rev-parse --show-toplevel 2>/dev/null)
if [ -z "$root" ]; then
  echo "scope-check: not inside a git repository" >&2
  exit 2
fi

scope_file="$root/.workflow/scope.txt"
if [ ! -f "$scope_file" ]; then
  echo "scope-check: no .workflow/scope.txt" >&2
  exit 2
fi

if ! git -C "$root" rev-parse --verify --quiet "$base" >/dev/null; then
  echo "scope-check: base branch '$base' not found" >&2
  exit 2
fi

source "$(dirname "${BASH_SOURCE[0]}")/scope-lib.sh"

changed=$(
  {
    git -C "$root" diff --name-only "$base"...HEAD
    git -C "$root" diff --name-only HEAD
    git -C "$root" ls-files --others --exclude-standard
  } | sort -u
)

total=0
outside=()
while IFS= read -r rel; do
  if [ -z "$rel" ]; then
    continue
  fi
  total=$((total + 1))
  if [[ "$rel" == .workflow/* || "$rel" == docs/runs/* || "$rel" == docs/reviews/* ]]; then
    continue
  fi
  if ! in_scope "$rel" "$scope_file"; then
    outside+=("$rel")
  fi
done <<<"$changed"

if [ "${#outside[@]}" -gt 0 ]; then
  echo "Scope check FAILED: ${#outside[@]} of $total changed files are outside the segment scope:"
  printf '  %s\n' "${outside[@]}"
  exit 1
fi

echo "Scope check passed: $total changed files, all in scope."
