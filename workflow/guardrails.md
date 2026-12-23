# Agent guardrails

Standards say what a project must have. Guardrails say what an agent may do.

## How each rule is enforced

The orchestrator is a model following instructions, so a rule it is merely told about is a request, not a lock. Each guardrail is built at one of three strengths:

| Strength | How it works | Used for |
|---|---|---|
| Instruction | Written into a skill or subagent definition. Usually followed, can be missed | Run log, dependencies, retry limit |
| Tool list | Each subagent is defined with the tools it may use | Permissions |
| Hook | A script that runs before an action and can refuse it | Secret gate, scope lock, no commits to `main`, no commands against deployed environments |

Use the strongest level a rule can take. A branch rule on the remote, where the plan allows it, is a fourth lock outside Claude entirely.

## Orchestrator

- Holds the state file and decides which stage runs next.
- Hands each task to exactly one agent.
- Checks every change against that agent's scope and permissions.
- Stops at every gate and waits for a human.
- Never writes code itself.

## Scope lock

- An agent touches only the files listed for its segment and only produces its stage's output.
- The orchestrator rejects any change outside that list.
- Escape: an agent that needs to go outside its scope stops and asks. The orchestrator brings the request to you.

## Permissions

| Agent | Can read | Can write | Can run |
|---|---|---|---|
| Grilling skill, spec mode | Brief, repo | Spec and decision map, in the project's specs folder | Nothing |
| Grilling skill, plan mode | Spec, repo | Plan and decision records, in the project's specs folder | Nothing |
| Orchestrator | Everything | State, run log and reviews in the project's specs folder; `~/.jig/work/<slug>/` | Checks, git on the specs branch and feature branches |
| `jig:builder` | Everything | Code within the segment's code paths, on its feature branch. Never its test paths | Build, local run, the check |
| `jig:tester` | Everything | Only the segment's test paths | Tests |
| `jig:code-reviewer`, `jig:test-reviewer`, `jig:business-reviewer` (Sonnet 5.5), `jig:security-reviewer` (Opus 5.5) | Everything | Nothing. Their reports are saved by the orchestrator | Nothing |
| `jig:writer` | Everything | In the code repo: `README.md`, `CHANGELOG.md`, `docs/` in a new project; only the files the plan lists in an existing one | Nothing |

No subagent may edit anything in a specs repo. While a project is active, the main conversation (grilling and the orchestrator) may not edit the code repo or another project's records.

The grilling skill runs in the main conversation because it has to talk to you. Builder, Tester, Reviewer and Writer are subagents with their own context and tool list.

No agent may:

- Merge a pull request, or commit to `main` in the code repo or a specs repo.
- Add a Jig file to the code repo.
- Run anything against a deployed environment. Agents write the script or command, name the target and the expected output, and a human runs it.
- Create a paid resource.

## What the hooks cover, and what they do not

| Hook | Blocks | Known gap |
|---|---|---|
| `secret-gate.sh` | Any `git commit`, `git push` or `gh pr create` that Claude runs when gitleaks finds a possible secret in it. It scans staged, changed and new untracked files for a commit, and every local commit not on a remote for a push. It also refuses when jq or gitleaks is missing or a scan errors | Only sees commands Claude runs, so a commit you make in a terminal relies on the project's pre-commit hook. Matches command text, so a disguised command could slip past. gitleaks finds keys and tokens, not personal details, unless you add your own rules |
| `scope-lock.sh` | Builder and tester edits outside the segment's scope or outside the code repo; builder edits to the segment's test paths and tester edits outside them; any subagent editing a specs repo; writer edits beyond its docs; while the project is active, main-conversation and other edits to the code repo or other projects' records | Only sees the Edit and Write tools. A file written by a shell command is caught later by `scope-check.sh`, which compares every changed file against the scope, and with `--role builder` or `--role tester` against what that role may touch since its handover. A record changed by a shell command in the specs worktree shows up as an uncommitted file at the next stage |
| `protect-main.sh` | Commits and history changes on `main`, pushes to `main`, force pushes, `gh pr merge`, deleting `main`, in a registered code repo or any specs checkout, whether reached from the working folder, through `cd` or through `git -C` | Matches command text, so an unusual phrasing could slip through. A commit message that quotes a blocked command is refused by mistake |
| `block-deployed.sh` | Cloud and remote commands (`aws`, `az`, `gcloud`, `kubectl`, `helm`, `ssh`, `scp`), Terraform commands that change infrastructure, `docker push`, the 1Password CLI | Matches command text. It is a seatbelt, not a sandbox |

`secret-gate.sh` acts in every repo, because a leaked secret costs the same in any of them, and scans each repo a command reaches, including a specs worktree through `git -C`. The other three act only in code repos registered in `~/.jig/projects.json` (looked up by `hooks/jig-lib.sh`), and `protect-main.sh` also in specs checkouts. `hooks/test-hooks.sh` runs 126 cases against them, plus the registry and project setup, in temporary folders only.

The secret gate uses the repo's own `.gitleaks.toml` when it has one. Otherwise it uses `~/.jig/gitleaks.toml` if that exists, else gitleaks' default rules. Copy `templates/gitleaks-personal.toml` there to add rules for your own details. That file stays on your machine, because it describes what you want kept out of repos.

Because agents cannot use the 1Password CLI, an agent cannot start an app that needs a real secret. You run that yourself.

## Retry limit

A segment gets three attempts at "Checks pass?". After the third failure the orchestrator stops and escalates, because repeated failure usually means the plan or spec is wrong. If a Medium or higher security finding is still open after the third attempt, the project rolls back to plan grilling instead.

## Contradiction rollback

When two decided things cannot both be true, the orchestrator halts, reports `[CONTRADICTION DETECTED]: X conflicts with Y` with the file and section of each, and rolls back to the grilling that preceded the failing step: spec work to spec grilling, plan and segment work to plan grilling. A rollback is not a failed attempt. The user may dismiss a false alarm, with a reason that is recorded.

## Security veto

An open Critical, High or Medium finding from `jig:security-reviewer` blocks every gate. At the spec and plan gates the user cannot approve past it. In a segment it is a failed attempt when the fix is in the code, and a rollback when the reviewer says the plan or spec is unsafe.

## No self-approval

Every reviewer is a separate agent from the Builder, with no memory of the build, and each reviewer works without seeing the others' reports. The same applies to the spec and plan reviews. The orchestrator is the panel's first member, but it only routes, runs the checks, cross-checks for contradictions and applies the verdict rules; it never judges its own work.

## Dependencies

An agent may add a package only if the approved plan names it. Anything new mid-build is an escalation.

## Run log

Every stage writes a short entry to `runs/` in the project's specs folder: what it did, why, and the outcome. This makes parked projects resumable and failed runs traceable, and feeds the lessons step at Wrap up.

## Tools before agents

Anything a deterministic tool can check is checked by a tool: tests, linting, security scans, scope checks, accessibility. Agents read the report and act on failures.
