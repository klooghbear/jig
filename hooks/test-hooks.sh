#!/usr/bin/env bash
# Runs every hook against simulated input in temporary folders. It never
# reads or writes your real ~/.jig: JIG_HOME points at a temporary folder.
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
work=$(realpath "$work")

export JIG_HOME="$work/jighome"
mkdir -p "$JIG_HOME"
g() { git -c user.email=test@example.com -c user.name=test "$@"; }

project="$work/project"
plain="$work/plain"
specs="$work/specs"
mkdir -p "$project/src/goals" "$plain" "$specs"
g -C "$project" init -q -b main
g -C "$project" commit -q --allow-empty -m "init"
g -C "$specs" init -q -b main
echo "# Specs" > "$specs/README.md"
g -C "$specs" add README.md
g -C "$specs" commit -q -m "init"
jq -n --arg p "$specs" '{default: "personal", specs: {personal: {path: $p}}}' > "$JIG_HOME/config.json"

pass=0
fail=0

expect() {
  local name="$1" want="$2" got="$3"
  if [ "$got" -eq "$want" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "FAIL  $name (wanted exit $want, got $got)"
  fi
}

bash_hook() {
  local hook="$1" dir="$2" command="$3"
  jq -n --arg cwd "$dir" --arg c "$command" '{cwd: $cwd, tool_name: "Bash", tool_input: {command: $c}}' \
    | CLAUDE_PROJECT_DIR="$dir" "$here/$hook" 2>/dev/null
  echo $?
}

edit_hook() {
  local dir="$1" agent="$2" file="$3"
  jq -n --arg cwd "$dir" --arg a "$agent" --arg f "$file" \
    '{cwd: $cwd, tool_name: "Edit", tool_input: {file_path: $f}} + (if $a == "" then {} else {agent_type: $a} end)' \
    | CLAUDE_PROJECT_DIR="$dir" "$here/scope-lock.sh" 2>/dev/null
  echo $?
}

# Registry and start-project.
"$here/start-project.sh" personal goals --code "$project" >/dev/null 2>&1
expect "start: registers a code repo"        0 $?
worktree="$JIG_HOME/work/goals/specs"
records="$worktree/jig/goals"
scope="$JIG_HOME/work/goals/scope.txt"
expect "start: code repo left clean"         0 "$([ -z "$(git -C "$project" status --porcelain)" ]; echo $?)"
expect "start: worktree on jig/goals"        0 "$([ "$(git -C "$worktree" symbolic-ref --short HEAD)" = jig/goals ]; echo $?)"
expect "start: records created"              0 "$([ -f "$records/project.json" ] && [ -f "$records/state.json" ] && [ -f "$records/brief.md" ]; echo $?)"
expect "start: specs main checkout untouched" 0 "$([ "$(git -C "$specs" symbolic-ref --short HEAD)" = main ] && [ -z "$(git -C "$specs" status --porcelain)" ]; echo $?)"
expect "start: duplicate repo refused"       1 "$("$here/start-project.sh" personal other --code "$project" >/dev/null 2>&1; echo $?)"
expect "start: duplicate slug refused"       1 "$("$here/start-project.sh" personal goals --code "$plain" >/dev/null 2>&1; echo $?)"
expect "start: unknown specs repo refused"   1 "$("$here/start-project.sh" nosuch thing --code "$plain" >/dev/null 2>&1; echo $?)"
expect "start: bad slug refused"             1 "$("$here/start-project.sh" personal Bad/Slug --code "$plain" >/dev/null 2>&1; echo $?)"
expect "start: not a git repo refused"       1 "$("$here/start-project.sh" personal plainone --code "$plain" >/dev/null 2>&1; echo $?)"
printf 'src/goals/\ntest: tests/goals/*\ntest: src/goals/*.test.ts\n# a comment\ncheck.sh\n' > "$scope"

expect "where: registered repo found"        0 "$("$here/where.sh" "$project" >/dev/null 2>&1; echo $?)"
expect "where: subfolder found"              0 "$("$here/where.sh" "$project/src/goals" >/dev/null 2>&1; echo $?)"
expect "where: unregistered folder"          1 "$("$here/where.sh" "$plain" >/dev/null 2>&1; echo $?)"
expect "where: sibling with same prefix"     1 "$(mkdir -p "${project}x"; "$here/where.sh" "${project}x" >/dev/null 2>&1; echo $?)"
expect "where: code_repo matches"            0 "$("$here/where.sh" "$project" | jq -e '.code_repo_match' >/dev/null; echo $?)"
expect "where: missing registry"             1 "$(JIG_HOME="$work/empty" "$here/where.sh" "$project" >/dev/null 2>&1; echo $?)"

g -C "$worktree" add jig/goals
g -C "$worktree" commit -q -m "Start goals"

expect "main: commit on main blocked"        2 "$(bash_hook protect-main.sh "$project" 'git commit -m "x"')"
expect "main: push on main blocked"          2 "$(bash_hook protect-main.sh "$project" 'git push')"
expect "main: inert outside workflow"        0 "$(bash_hook protect-main.sh "$plain" 'git push origin main')"

git -C "$project" checkout -q -b feature/goals

expect "main: commit on feature allowed"     0 "$(bash_hook protect-main.sh "$project" 'git commit -m "add goals"')"
expect "main: push feature allowed"          0 "$(bash_hook protect-main.sh "$project" 'git push -u origin feature/goals')"
expect "main: push to main blocked"          2 "$(bash_hook protect-main.sh "$project" 'git push origin main')"
expect "main: push refspec to main blocked"  2 "$(bash_hook protect-main.sh "$project" 'git push origin feature/goals:main')"
expect "main: force push blocked"            2 "$(bash_hook protect-main.sh "$project" 'git push --force origin feature/goals')"
expect "main: short force push blocked"      2 "$(bash_hook protect-main.sh "$project" 'git push -f')"
expect "main: gh pr merge blocked"           2 "$(bash_hook protect-main.sh "$project" 'gh pr merge 3 --squash')"
expect "main: gh pr create allowed"          0 "$(bash_hook protect-main.sh "$project" 'gh pr create --fill')"
expect "main: switch then merge blocked"     2 "$(bash_hook protect-main.sh "$project" 'git checkout main && git merge feature/goals')"
expect "main: plain checkout main allowed"   0 "$(bash_hook protect-main.sh "$project" 'git checkout main')"
expect "main: delete main blocked"           2 "$(bash_hook protect-main.sh "$project" 'git branch -D main')"
expect "main: non-git command allowed"       0 "$(bash_hook protect-main.sh "$project" './check.sh')"
expect "main: branch named maintenance ok"   0 "$(bash_hook protect-main.sh "$project" 'git push origin feature/maintenance')"
expect "main: specs worktree commit allowed" 0 "$(bash_hook protect-main.sh "$project" "git -C $worktree commit -m Log")"
expect "main: specs -C commit on main blocked" 2 "$(bash_hook protect-main.sh "$project" "git -C $specs commit -m x")"
expect "main: specs cd commit on main blocked" 2 "$(bash_hook protect-main.sh "$project" "cd $specs && git add . && git commit -m x")"
expect "main: cwd in specs on main blocked"  2 "$(bash_hook protect-main.sh "$specs" 'git commit -m x')"
expect "main: specs push to main blocked"    2 "$(bash_hook protect-main.sh "$project" "git -C $worktree push origin jig/goals:main")"
expect "main: specs branch push allowed"     0 "$(bash_hook protect-main.sh "$project" "git -C $worktree push -u origin jig/goals")"
expect "main: specs -C from plain blocked"   2 "$(bash_hook protect-main.sh "$plain" "git -C $specs commit -m x")"
expect "main: -C read on main allowed"       0 "$(bash_hook protect-main.sh "$project" "git -C $specs log --oneline -3")"
git -C "$project" checkout -q main
expect "main: specs commit while code on main" 0 "$(bash_hook protect-main.sh "$project" "git -C $worktree commit -m Log")"
git -C "$project" checkout -q feature/goals

expect "deploy: terraform apply blocked"     2 "$(bash_hook block-deployed.sh "$project" 'terraform apply -auto-approve')"
expect "deploy: terraform chdir blocked"     2 "$(bash_hook block-deployed.sh "$project" 'terraform -chdir=infra destroy')"
expect "deploy: terraform plan allowed"      0 "$(bash_hook block-deployed.sh "$project" 'terraform plan')"
expect "deploy: terraform fmt allowed"       0 "$(bash_hook block-deployed.sh "$project" 'terraform fmt -check')"
expect "deploy: aws blocked"                 2 "$(bash_hook block-deployed.sh "$project" 'aws s3 ls')"
expect "deploy: chained aws blocked"         2 "$(bash_hook block-deployed.sh "$project" 'cd infra && aws ssm get-parameter --name x')"
expect "deploy: second line kubectl blocked" 2 "$(bash_hook block-deployed.sh "$project" $'echo hi\nkubectl get pods')"
expect "deploy: ssh blocked"                 2 "$(bash_hook block-deployed.sh "$project" 'ssh pi@weather.local')"
expect "deploy: 1Password blocked"           2 "$(bash_hook block-deployed.sh "$project" 'op read op://Personal/app/password')"
expect "deploy: word in message allowed"     0 "$(bash_hook block-deployed.sh "$project" 'git commit -m "add aws notes"')"
expect "deploy: grep for word allowed"       0 "$(bash_hook block-deployed.sh "$project" 'grep -r ssh docs/')"
expect "deploy: docker build allowed"        0 "$(bash_hook block-deployed.sh "$project" 'docker build -t app .')"
expect "deploy: docker push blocked"         2 "$(bash_hook block-deployed.sh "$project" 'docker push registry/app')"
expect "deploy: tests allowed"               0 "$(bash_hook block-deployed.sh "$project" 'dotnet test')"
expect "deploy: inert outside workflow"      0 "$(bash_hook block-deployed.sh "$plain" 'aws s3 ls')"

expect "scope: builder in scope"             0 "$(edit_hook "$project" jig:builder "$project/src/goals/Goal.cs")"
expect "scope: builder nested in scope"      0 "$(edit_hook "$project" jig:builder "$project/src/goals/models/Week.cs")"
expect "scope: builder relative path"        0 "$(edit_hook "$project" jig:builder "src/goals/Goal.cs")"
expect "scope: builder exact file"           0 "$(edit_hook "$project" jig:builder "$project/check.sh")"
expect "scope: builder out of scope"         2 "$(edit_hook "$project" jig:builder "$project/src/history/History.cs")"
expect "scope: builder escapes with dots"    2 "$(edit_hook "$project" jig:builder "$project/src/goals/../history/History.cs")"
expect "scope: builder outside project"      2 "$(edit_hook "$project" jig:builder "$plain/notes.md")"
expect "scope: builder edits scope file"     2 "$(edit_hook "$project" jig:builder "$scope")"
expect "scope: builder edits records"        2 "$(edit_hook "$project" jig:builder "$records/plan.md")"
expect "scope: tester edits records"         2 "$(edit_hook "$project" jig:tester "$records/state.json")"
expect "scope: tester in scope"              0 "$(edit_hook "$project" jig:tester "$project/tests/goals/GoalTests.cs")"
expect "scope: builder edits test blocked"   2 "$(edit_hook "$project" jig:builder "$project/tests/goals/GoalTests.cs")"
expect "scope: tester edits code blocked"    2 "$(edit_hook "$project" jig:tester "$project/src/goals/Goal.cs")"
expect "scope: tester test out of scope"     2 "$(edit_hook "$project" jig:tester "$project/tests/history/HistoryTests.cs")"
expect "scope: builder colocated test blocked" 2 "$(edit_hook "$project" jig:builder "$project/src/goals/goal.test.ts")"
expect "scope: tester colocated test allowed" 0 "$(edit_hook "$project" jig:tester "$project/src/goals/goal.test.ts")"
expect "scope: builder colocated code allowed" 0 "$(edit_hook "$project" jig:builder "$project/src/goals/goal.ts")"
cp "$scope" "$work/scope.keep"
printf 'src/goals/\ntests/goals/*\n' > "$scope"
expect "scope: tester with no test paths"    2 "$(edit_hook "$project" jig:tester "$project/tests/goals/GoalTests.cs")"
printf '*\ntest: *\n' > "$scope"
expect "scope: builder when all are tests"   2 "$(edit_hook "$project" jig:builder "$project/src/goals/Goal.cs")"
mv "$work/scope.keep" "$scope"
expect "scope: writer docs allowed"          0 "$(edit_hook "$project" jig:writer "$project/docs/usage.md")"
expect "scope: writer readme allowed"        0 "$(edit_hook "$project" jig:writer "$project/README.md")"
expect "scope: writer code blocked"          2 "$(edit_hook "$project" jig:writer "$project/src/goals/Goal.cs")"
expect "scope: writer records blocked"       2 "$(edit_hook "$project" jig:writer "$records/adr/0001-x.md")"
expect "scope: code reviewer blocked"        2 "$(edit_hook "$project" jig:code-reviewer "$project/docs/review.md")"
expect "scope: test reviewer blocked"        2 "$(edit_hook "$project" jig:test-reviewer "$project/tests/goals/GoalTests.cs")"
expect "scope: business reviewer blocked"    2 "$(edit_hook "$project" jig:business-reviewer "$records/spec.md")"
expect "scope: security reviewer blocked"    2 "$(edit_hook "$project" jig:security-reviewer "$project/src/goals/Goal.cs")"
expect "scope: old reviewer name blocked"    2 "$(edit_hook "$project" jig:reviewer "$project/docs/review.md")"
expect "scope: unknown jig agent blocked"  2 "$(edit_hook "$project" jig:planner "$project/docs/notes.md")"
expect "scope: main edits records"           0 "$(edit_hook "$project" "" "$records/spec.md")"
expect "scope: main edits work file"         0 "$(edit_hook "$project" "" "$JIG_HOME/work/goals/decision-current.md")"
expect "scope: main edits registry"          0 "$(edit_hook "$project" "" "$JIG_HOME/projects.json")"
expect "scope: main edits elsewhere"         0 "$(edit_hook "$project" "" "$plain/notes.md")"
expect "scope: main edits code blocked"      2 "$(edit_hook "$project" "" "$project/src/goals/Goal.cs")"
expect "scope: main edits specs main blocked" 2 "$(edit_hook "$project" "" "$specs/README.md")"
expect "scope: main edits worktree root blocked" 2 "$(edit_hook "$project" "" "$worktree/README.md")"
expect "scope: other subagent code blocked"  2 "$(edit_hook "$project" Explore "$project/notes.md")"
expect "scope: inert outside workflow"       0 "$(edit_hook "$plain" jig:builder "$plain/anything.txt")"
jq '.status = "parked"' "$records/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$records/state.json"
expect "scope: main edits code when parked"  0 "$(edit_hook "$project" "" "$project/src/goals/Goal.cs")"
expect "scope: builder still locked when parked" 2 "$(edit_hook "$project" jig:builder "$project/src/history/History.cs")"
jq '.status = "active" | .stage = "done"' "$records/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$records/state.json"
expect "scope: main edits code when done"    0 "$(edit_hook "$project" "" "$project/src/goals/Goal.cs")"
jq '.status = "active" | .stage = "clarify"' "$records/state.json" > "$work/state.tmp" && mv "$work/state.tmp" "$records/state.json"
jq '.mode = "existing"' "$records/project.json" > "$work/p.tmp" && mv "$work/p.tmp" "$records/project.json"
expect "scope: existing writer unlisted blocked" 2 "$(edit_hook "$project" jig:writer "$project/docs/usage.md")"
expect "scope: existing writer listed allowed" 0 "$(edit_hook "$project" jig:writer "$project/src/goals/README.md")"
jq '.mode = "new"' "$records/project.json" > "$work/p.tmp" && mv "$work/p.tmp" "$records/project.json"
expect "deploy: registry lookup active"      2 "$(bash_hook block-deployed.sh "$project/src/goals" 'aws s3 ls')"

rm "$scope"
expect "scope: builder with no scope file"   2 "$(edit_hook "$project" jig:builder "$project/src/goals/Goal.cs")"
printf 'src/goals/\ntest: tests/goals/*\n' > "$scope"

cd "$project" || exit 1
mkdir -p tests/goals
echo "x" > src/goals/Goal.cs
"$here/scope-check.sh" --role builder main >/dev/null 2>&1
expect "check: builder code change passes"   0 $?
echo "x" > tests/goals/GoalTests.cs
"$here/scope-check.sh" main >/dev/null 2>&1
expect "check: in-scope changes pass"        0 $?
"$here/scope-check.sh" --role builder main >/dev/null 2>&1
expect "check: builder test change fails"    1 $?
"$here/scope-check.sh" --role tester main >/dev/null 2>&1
expect "check: tester with code change fails" 1 $?
g checkout -q -b feature/role-check
g add src/goals/Goal.cs
g commit -q -m "build"
start=$(git rev-parse HEAD)
"$here/scope-check.sh" --role tester "$start" >/dev/null 2>&1
expect "check: tester since start passes"    0 $?
"$here/scope-check.sh" --role builder "$start" >/dev/null 2>&1
expect "check: builder since start fails"    1 $?
"$here/scope-check.sh" --role reviewer main >/dev/null 2>&1
expect "check: unknown role refused"         2 $?
"$here/scope-check.sh" --role >/dev/null 2>&1
expect "check: role without a name refused"  2 $?
mkdir -p src/history
echo "x" > src/history/History.cs
"$here/scope-check.sh" main >/dev/null 2>&1
expect "check: out-of-scope change fails"    1 $?
(cd "$plain" && "$here/scope-check.sh" main >/dev/null 2>&1)
expect "check: unregistered repo refused"    2 $?

# Secret gate. The fake token is built at run time so this file holds no secret.
if command -v gitleaks >/dev/null 2>&1; then
  gate="$work/gate"
  mkdir -p "$gate"
  git -C "$gate" init -q -b feature/x
  gcommit() { g -C "$gate" commit -q "$@"; }
  echo "hello" > "$gate/app.txt"
  git -C "$gate" add app.txt
  gcommit -m "init"
  token="ghp_$(head -c 500 /dev/urandom | tr -dc 'A-Za-z0-9' | head -c 36)"

  expect "gate: unrelated command allowed"     0 "$(bash_hook secret-gate.sh "$gate" "git status")"
  expect "gate: clean push allowed"            0 "$(bash_hook secret-gate.sh "$gate" "git push origin feature/x")"
  echo "more" >> "$gate/app.txt"; git -C "$gate" add app.txt
  expect "gate: clean commit allowed"          0 "$(bash_hook secret-gate.sh "$gate" "git commit -m ok")"
  gcommit -m "more"
  expect "gate: not a repo allowed"            0 "$(bash_hook secret-gate.sh "$plain" "git commit -m x")"

  echo "token = \"$token\"" > "$gate/conf.txt"
  echo "conf.txt" > "$gate/.gitignore"
  git -C "$gate" add .gitignore
  expect "gate: ignored secret allowed"        0 "$(bash_hook secret-gate.sh "$gate" "git commit -m ignore")"
  gcommit -m "ignore"

  echo "token = \"$token\"" > "$gate/new.txt"
  expect "gate: untracked secret blocked"      2 "$(bash_hook secret-gate.sh "$gate" "git add . && git commit -m new")"
  git -C "$gate" add new.txt
  expect "gate: staged secret blocked"         2 "$(bash_hook secret-gate.sh "$gate" "git commit -m new")"
  expect "gate: commit via -C blocked"         2 "$(bash_hook secret-gate.sh "$plain" "git -C $gate commit -m new")"
  expect "gate: commit via cd blocked"         2 "$(bash_hook secret-gate.sh "$plain" "cd \"$gate\" && git commit -m new")"
  expect "gate: missing gitleaks blocks"       2 "$(jq -n --arg cwd "$gate" '{cwd: $cwd, tool_name: "Bash", tool_input: {command: "git commit -m x"}}' | PATH=/usr/bin:/bin "$here/secret-gate.sh" 2>/dev/null; echo $?)"
  git -C "$gate" rm -q --cached new.txt; rm "$gate/new.txt"

  echo "token = \"$token\"" >> "$gate/app.txt"
  expect "gate: unstaged secret with -a blocked" 2 "$(bash_hook secret-gate.sh "$gate" "git commit -am edit")"
  git -C "$gate" add app.txt; gcommit -m "leak"
  expect "gate: push of leaked commit blocked" 2 "$(bash_hook secret-gate.sh "$gate" "git push -u origin feature/x")"
  expect "gate: gh pr create blocked"          2 "$(bash_hook secret-gate.sh "$gate" "gh pr create --fill")"

  echo "clean" > "$records/runs.md"; g -C "$worktree" add -A
  expect "gate: clean specs commit via -C"     0 "$(bash_hook secret-gate.sh "$project" "git -C $worktree commit -m Log")"
  echo "token = \"$token\"" > "$records/notes.md"
  expect "gate: specs secret via -C blocked"   2 "$(bash_hook secret-gate.sh "$project" "git -C $worktree add -A && git -C $worktree commit -m Log")"
  rm "$records/notes.md"
else
  echo "SKIP  secret gate tests: gitleaks is not installed"
  fail=$((fail + 1))
fi

echo "$pass passed, $fail failed"
if [ "$fail" -gt 0 ]; then
  exit 1
fi
