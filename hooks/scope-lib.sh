#!/usr/bin/env bash

in_scope() {
  local rel="$1" scope_file="$2" pattern
  while IFS= read -r pattern || [ -n "$pattern" ]; do
    pattern="${pattern%%#*}"
    pattern="${pattern#"${pattern%%[![:space:]]*}"}"
    pattern="${pattern%"${pattern##*[![:space:]]}"}"
    if [ -z "$pattern" ]; then
      continue
    fi
    if [[ "$pattern" == */ ]]; then
      pattern="${pattern}*"
    fi
    # Unquoted on purpose: scope lines are glob patterns.
    if [[ "$rel" == $pattern ]]; then
      return 0
    fi
  done < "$scope_file"
  return 1
}
