#!/usr/bin/env bash

# Scope lines are globs relative to the code repo. A line starting with
# "test:" names test files: only jig:tester may edit them.
scope_match() {
  local rel="$1" scope_file="$2" kind="${3:-any}" line pattern is_test
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    if [ -z "$line" ]; then
      continue
    fi
    is_test=false
    pattern="$line"
    if [[ "$line" == test:* ]]; then
      is_test=true
      pattern="${line#test:}"
      pattern="${pattern#"${pattern%%[![:space:]]*}"}"
    fi
    if [ -z "$pattern" ]; then
      continue
    fi
    if [ "$kind" = test ] && [ "$is_test" = false ]; then
      continue
    fi
    if [ "$kind" = code ] && [ "$is_test" = true ]; then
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

in_scope() {
  scope_match "$1" "$2" any
}

in_test_scope() {
  scope_match "$1" "$2" test
}

builder_may_edit() {
  scope_match "$1" "$2" code && ! in_test_scope "$1" "$2"
}

has_test_scope() {
  grep -Eq '^[[:space:]]*test:[[:space:]]*[^[:space:]#]' "$1"
}

# A "test: *" line would make every file a test file and lock the builder out.
test_scope_covers_all() {
  grep -Eq '^[[:space:]]*test:[[:space:]]*\*{1,2}/?[[:space:]]*(#.*)?$' "$1"
}
