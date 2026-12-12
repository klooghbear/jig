#!/usr/bin/env bash
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

project="$work/project"
plain="$work/plain"
mkdir -p "$project/.workflow" "$project/src/goals" "$plain"
git -C "$project" init -q -b main
git -C "$project" -c user.email=test@example.com -c user.name=test commit -q --allow-empty -m "init"
printf 'src/goals/\ntests/goals/*\n# a comment\ncheck.sh\n' > "$project/.workflow/scope.txt"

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
expect "scope: builder edits scope file"     2 "$(edit_hook "$project" jig:builder "$project/.workflow/scope.txt")"
expect "scope: tester in scope"              0 "$(edit_hook "$project" jig:tester "$project/tests/goals/GoalTests.cs")"
expect "scope: writer docs allowed"          0 "$(edit_hook "$project" jig:writer "$project/docs/usage.md")"
expect "scope: writer readme allowed"        0 "$(edit_hook "$project" jig:writer "$project/README.md")"
expect "scope: writer code blocked"          2 "$(edit_hook "$project" jig:writer "$project/src/goals/Goal.cs")"
expect "scope: reviewer blocked"             2 "$(edit_hook "$project" jig:reviewer "$project/docs/review.md")"
expect "scope: unknown jig agent blocked"  2 "$(edit_hook "$project" jig:planner "$project/docs/plan.md")"
expect "scope: main conversation allowed"    0 "$(edit_hook "$project" "" "$project/.workflow/state.json")"
expect "scope: other subagent allowed"       0 "$(edit_hook "$project" Explore "$project/notes.md")"
expect "scope: inert outside workflow"       0 "$(edit_hook "$plain" jig:builder "$plain/anything.txt")"

rm "$project/.workflow/scope.txt"
expect "scope: builder with no scope file"   2 "$(edit_hook "$project" jig:builder "$project/src/goals/Goal.cs")"
printf 'src/goals/\ntests/goals/*\n' > "$project/.workflow/scope.txt"

cd "$project" || exit 1
mkdir -p tests/goals docs/runs
echo "x" > src/goals/Goal.cs
echo "x" > tests/goals/GoalTests.cs
echo "x" > docs/runs/segment-1.md
mkdir -p docs/reviews
echo "x" > docs/reviews/segment-1.md
"$here/scope-check.sh" main >/dev/null 2>&1
expect "check: in-scope changes pass"        0 $?
mkdir -p src/history
echo "x" > src/history/History.cs
"$here/scope-check.sh" main >/dev/null 2>&1
expect "check: out-of-scope change fails"    1 $?

# Secret gate. The fake token is built at run time so this file holds no secret.
if command -v gitleaks >/dev/null 2>&1; then
  gate="$work/gate"
  mkdir -p "$gate"
  git -C "$gate" init -q -b feature/x
  gcommit() { git -C "$gate" -c user.email=test@example.com -c user.name=test commit -q "$@"; }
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
else
  echo "SKIP  secret gate tests: gitleaks is not installed"
  fail=$((fail + 1))
fi

echo "$pass passed, $fail failed"
if [ "$fail" -gt 0 ]; then
  exit 1
fi
