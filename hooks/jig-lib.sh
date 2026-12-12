#!/usr/bin/env bash
# Shared helpers for Jig's hooks and tools. Source it, do not run it.
#
# Jig keeps nothing in the code repo. Two local files say where things are:
#   $JIG_HOME/config.json    specs repos by name: {"specs": {"personal": {"path": "~/dev/specs"}}}
#   $JIG_HOME/projects.json  code repo path -> {"specs": name, "slug": slug, "worktree": path}
# JIG_HOME defaults to ~/.jig. Tests point it at a temporary folder.

jig_home() {
  printf '%s\n' "${JIG_HOME:-$HOME/.jig}"
}

# Expands a leading ~ and makes the path absolute and normal, without
# requiring it to exist.
jig_abs() {
  local p="$1" base="${2:-$PWD}"
  p="${p/#\~/$HOME}"
  [[ "$p" != /* ]] && p="$base/$p"
  realpath -m -- "$p"
}

# The git top folder of a path, or the path itself outside git.
jig_top() {
  local d
  d=$(jig_abs "$1")
  git -C "$d" rev-parse --show-toplevel 2>/dev/null || printf '%s\n' "$d"
}

# Looks up the Jig project that a folder belongs to. Returns 0 and sets the
# JIG_* variables when the folder is inside a registered code repo, 1 when it
# is not, and 2 when the registry exists but cannot be read (for example jq is
# missing), so callers can fail closed.
jig_lookup() {
  local dir="$1" home registry top entry
  home=$(jig_home)
  registry="$home/projects.json"
  JIG_CODE="" JIG_SPECS="" JIG_SLUG="" JIG_WORKTREE="" JIG_PROJECT="" JIG_WORK=""
  JIG_SPECS_REPO="" JIG_STATUS="" JIG_STAGE="" JIG_MODE=""
  [ -f "$registry" ] || return 1
  command -v jq >/dev/null 2>&1 || return 2
  [ -n "$dir" ] || return 1
  top=$(jig_top "$dir")
  # Longest registered path that is the folder itself or a parent of it.
  entry=$(jq -c --arg top "$top" '
      to_entries
      | map(select(.key as $k | $top == $k or ($top | startswith($k + "/"))))
      | sort_by(.key | length) | last // empty' "$registry" 2>/dev/null) || return 2
  [ -n "$entry" ] || return 1
  JIG_CODE=$(jq -r '.key' <<<"$entry")
  JIG_SPECS=$(jq -r '.value.specs // empty' <<<"$entry")
  JIG_SLUG=$(jq -r '.value.slug // empty' <<<"$entry")
  [ -n "$JIG_SLUG" ] || return 2
  JIG_WORK="$home/work/$JIG_SLUG"
  JIG_WORKTREE=$(jq -r '.value.worktree // empty' <<<"$entry")
  JIG_WORKTREE=$(jig_abs "${JIG_WORKTREE:-$JIG_WORK/specs}")
  JIG_PROJECT="$JIG_WORKTREE/jig/$JIG_SLUG"
  if [ -f "$home/config.json" ]; then
    JIG_SPECS_REPO=$(jq -r --arg n "$JIG_SPECS" '.specs[$n].path // empty' "$home/config.json" 2>/dev/null)
    [ -n "$JIG_SPECS_REPO" ] && JIG_SPECS_REPO=$(jig_abs "$JIG_SPECS_REPO")
  fi
  JIG_STATUS=$(jq -r '.status // empty' "$JIG_PROJECT/state.json" 2>/dev/null)
  JIG_STATUS="${JIG_STATUS:-active}"
  JIG_STAGE=$(jq -r '.stage // empty' "$JIG_PROJECT/state.json" 2>/dev/null)
  JIG_MODE=$(jq -r '.mode // empty' "$JIG_PROJECT/project.json" 2>/dev/null)
  JIG_MODE="${JIG_MODE:-new}"
  return 0
}

# Every specs checkout on this machine, one per line: each configured specs
# repo and each project worktree.
jig_specs_roots() {
  local home
  home=$(jig_home)
  command -v jq >/dev/null 2>&1 || return 0
  if [ -f "$home/config.json" ]; then
    jq -r '.specs // {} | .[].path // empty' "$home/config.json" 2>/dev/null \
      | while IFS= read -r p; do [ -n "$p" ] && jig_abs "$p"; done
  fi
  if [ -f "$home/projects.json" ]; then
    jq -r --arg home "$home" 'to_entries[] | .value.worktree // ($home + "/work/" + .value.slug + "/specs")' \
      "$home/projects.json" 2>/dev/null \
      | while IFS= read -r p; do [ -n "$p" ] && jig_abs "$p"; done
  fi
}

# Succeeds when the path is inside a specs checkout.
jig_in_specs() {
  local abs root
  abs=$(jig_abs "$1")
  while IFS= read -r root; do
    [ -n "$root" ] || continue
    if [[ "$abs" == "$root" || "$abs" == "$root"/* ]]; then
      return 0
    fi
  done < <(jig_specs_roots)
  return 1
}

# Every folder a shell command may act in: the working folder plus each
# `git -C <dir>` and `cd <dir>` target. Over-matching is fine for callers that
# only scan.
jig_command_dirs() {
  local cmd="$1" cwd="$2" d
  printf '%s\n' "$cwd"
  grep -Eo -- '(-C|cd)[[:space:]]+("[^"]+"|'"'"'[^'"'"']+'"'"'|[^[:space:];&|]+)' <<<"$cmd" \
    | sed -E 's/^(-C|cd)[[:space:]]+//; s/^"(.*)"$/\1/; s/^'"'"'(.*)'"'"'$/\1/' \
    | while IFS= read -r d; do [ -n "$d" ] && jig_abs "$d" "$cwd"; done
}

# Splits a shell command into simple commands and prints, for each git
# command, the folder it acts in and the command, separated by a tab. It
# follows `cd` from one simple command to the next and honours `git -C`.
jig_git_targets() {
  local cmd="$1" dir="$2" part target
  dir=$(jig_abs "$dir")
  while IFS= read -r part; do
    part="${part#"${part%%[![:space:]]*}"}"
    part="${part#\(}"
    if [[ "$part" =~ ^cd[[:space:]]+(\"[^\"]+\"|\'[^\']+\'|[^[:space:]]+) ]]; then
      target="${BASH_REMATCH[1]}"
      target="${target#[\"\']}"; target="${target%[\"\']}"
      dir=$(jig_abs "$target" "$dir")
      continue
    fi
    if [[ "$part" =~ (^|[[:space:]])git([[:space:]]|$) ]]; then
      target="$dir"
      if [[ "$part" =~ git[[:space:]]+([^[:space:]]+[[:space:]]+)*-C[[:space:]]+(\"[^\"]+\"|\'[^\']+\'|[^[:space:]]+) ]]; then
        target="${BASH_REMATCH[2]}"
        target="${target#[\"\']}"; target="${target%[\"\']}"
        target=$(jig_abs "$target" "$dir")
      fi
      printf '%s\t%s\n' "$target" "$part"
    fi
  done < <(sed -E 's/(&&|\|\||;|\||\$\(|`)/\n/g' <<<"$cmd")
}
