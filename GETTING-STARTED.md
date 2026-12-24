# Getting started

How to take this workflow from a design to something proven on a real project, on your own machine, without burning through usage.

## 1. Where things stand

Everything is drafted: two skills, four subagents, three hooks and a scope check, packaged as a Claude Code plugin. What has and has not been verified:

| Piece | State |
|---|---|
| Hooks, scope check and project setup | Logic tested with 126 simulated cases in temporary folders (`hooks/test-hooks.sh`). Not yet run inside Claude Code |
| Plugin packaging | `claude plugin validate` passes and it loads as `jig@skills-dir`. Not yet run on a project |
| Skills and subagents | Written to the documented formats. Never run |

So the pieces exist, and none is proven. The goal of this phase is narrow: **prove the workflow on one small real project.** No new ideas get added until that project has gone from brief to working result and a retro has been written.

## 2. The approach: test in slices

Everything is installed at once, and tested one piece at a time. When a piece stalls, fix it in the `jig` repo, start a fresh session, and carry on.

There are two ways to drive the first project:

- **By hand.** Run `/jig:grill spec`, then ask for the review panel subagents by name, and so on. A broken piece is obvious because you ran it directly, and it costs the fewest tokens.
- **With the orchestrator.** Run `/jig:run` and let it pick the stage. Less typing, and it is the least proven piece.

A sensible mix: use `/jig:run` from the start, and drop to running a piece by hand whenever something looks wrong.

| Slice | Piece | What it proves |
|---|---|---|
| 1 | `/jig:grill spec` | Grilling produces a spec you agree with |
| 2 | Review panel (`jig:business-reviewer`, `jig:security-reviewer` at the spec gate) | Independent critiques catch real gaps |
| 3 | `/jig:grill plan` | The plan answers every standard and splits into segments |
| 4 | Segment zero and `check.sh` | Checks give a trustworthy pass or fail |
| 5 | `jig:builder` and `jig:tester` | One segment goes from plan to passing checks |
| 6 | Hooks | Scope lock and branch protection hold inside Claude Code |
| 7 | `/jig:run` | The whole flow runs from one command |

### What you type

| Command | What it does |
|---|---|
| `/jig:run` | Runs the next stage of the project in the current folder, then stops |
| `/jig:run status` | Shows where the records live, the stage, segment and recent history |
| `/jig:grill spec` | Grilling for the spec, run directly |
| `/jig:grill plan` | Grilling for the plan, run directly |

`/jig:run` does one stage per invocation on purpose. Start a fresh session between stages.

## 3. Tools to set up

Everything below runs locally in Ubuntu on WSL2. Two pieces are off the machine: a private GitHub repo per project, and a private specs repo for Jig's records, used for backup and for reviewing pull requests. If you want nothing off the machine at all, skip `gh` and review each segment as a local branch diff instead. The gate works the same way, you just lose the pull request page.

| Tool | What it is for | Needed from |
|---|---|---|
| Claude Code | Runs skills and subagents | Slice 1 |
| git | Version control | Slice 1 |
| VS Code with a Mermaid preview extension | Viewing the decision map | Slice 1 |
| `gh` (GitHub CLI) | Creating private repos and pull requests | Slice 1, optional |
| .NET SDK or Node.js | Whichever stack the project uses | Slice 4 |
| `jq` | Reading JSON in hook scripts. The hooks block until it is installed | Step 2 |
| gitleaks | Secret scanning: the Claude-side secret gate, plus pre-commit and `check.sh` in each project. Use a current release, since Ubuntu's package is too old | Step 2 |
| Semgrep | Code scanning in `check.sh` | Slice 4 |
| pre-commit | Runs hooks before each commit | Slice 4 |
| SQLite and DB Browser for SQLite | Local database and a way to look inside it | When the project stores data |
| 1Password CLI | Resolving `op://` references in `.env` | When the project has a secret |
| Docker | Running the project in Compose | Only if the plan calls for it |

Install only what the next slice needs. To get through grilling and the two gates you need Claude Code, git, a Mermaid preview, `jq` and gitleaks.

Check what you already have (zsh). These only print versions and change nothing:

```zsh
claude --version
git --version
gh --version
dotnet --version
node --version
jq --version
gitleaks version
semgrep --version
pre-commit --version
sqlite3 --version
op --version
docker --version
```

Anything that reports "command not found" is not installed. Install each from its official instructions, since package names and methods change.

## 4. Where things live

Each place has one job.

| Place | Holds | Changes when |
|---|---|---|
| `jig` repo | The workflow itself, as a Claude Code plugin: these docs, standards, skills, subagent definitions, hooks, templates | You improve the workflow |
| `~/.claude/skills/jig` | A symlink to the repo, so Claude Code loads it as the `jig@skills-dir` plugin in every project | Once, at setup |
| A specs repo, such as `~/dev/specs` | One folder per project, `jig/<slug>/`: brief, spec, plan, decision map, decision records, reviews, run log, state | You work on a project, always on the branch `jig/<slug>` |
| Each code repo | The code, and nothing of Jig's | A segment changes it |
| `~/.jig/` | Local only, never in a repo: `config.json`, `projects.json`, `work/`, `retros/`, `gitleaks.toml` | You start or finish a project |

The `jig` repo is the source of truth and there is no installed copy. Edits in the repo take effect in the next Claude Code session, and every change stays in git.

Layout of the `jig` repo:

```
jig/
  .claude-plugin/  plugin.json (name, version), marketplace.json (local)
  README.md
  GETTING-STARTED.md
  PARKED.md
  CHANGELOG.md
  workflow/        overview.md, guardrails.md
  standards/       one file per topic
  templates/       brief.md, retro.md, project.json, state.json, config.json,
                   gitleaks-personal.toml
  skills/          grill/, run/
  agents/          builder.md, tester.md, writer.md, code-reviewer.md,
                   test-reviewer.md, business-reviewer.md, security-reviewer.md
  hooks/           hooks.json, secret-gate.sh, scope-lock.sh, protect-main.sh,
                   block-deployed.sh, scope-check.sh, scope-lib.sh, jig-lib.sh,
                   where.sh, start-project.sh, test-hooks.sh
```

The plugin namespaces everything: the skills are `/jig:run` and `/jig:grill`, and the subagents are `jig:builder`, `jig:tester`, `jig:writer`, `jig:code-reviewer`, `jig:test-reviewer`, `jig:business-reviewer`, `jig:security-reviewer`. Inside skill files, `<jig>` stands for the plugin folder. Agent files use `${CLAUDE_PLUGIN_ROOT}`, which Claude Code fills in.

`hooks/hooks.json` registers the hooks when the plugin loads. Nothing goes into `~/.claude/settings.json`.

### Code repo, specs repo and `~/.jig`

Jig never adds a file to a code repo. That is what lets it run on repos you do not own, such as work repos, without anything of Jig's reaching a commit or pull request. Records of how something was built live in a specs repo instead, where their owners can review them separately.

| File | Holds | In git |
|---|---|---|
| `~/.jig/config.json` | The specs repos you use, by name and local path, such as `personal` and `work` | Never |
| `~/.jig/projects.json` | The registry: each code repo's path, its specs repo, slug and worktree. Written by `/jig:run` | Never |
| `~/.jig/work/<slug>/specs/` | A git worktree of the specs repo on `jig/<slug>`, so several projects can be active at once and your main checkout is never touched | Its contents are, on `jig/<slug>` |
| `~/.jig/work/<slug>/scope.txt` | The current segment's allowed files | Never |
| `~/.jig/work/<slug>/decision-current.md` | The options drawn for the question being asked | Never |
| `jig/<slug>/project.json` | Per-project settings: `code_repo`, `mode`, `merge`, `check`, `conventions` | Yes, on `jig/<slug>` |
| `jig/<slug>/state.json` | Stage, segment, attempts, specs PR, history | Yes, on `jig/<slug>` |

All specs changes go on `jig/<slug>`, never on `main`. Approving a gate is your commit on that branch. The orchestrator commits bookkeeping, pushes the branch after each gate and keeps one pull request open per project, from the spec gate on. Only a human merges it.

**The hooks act only in code repos listed in `~/.jig/projects.json`**, plus specs checkouts for branch protection. Everywhere else they do nothing, except the secret gate, which acts in every repo.

## 5. Step by step

### Step 0. Check your tools

Run the version checks in section 3. Install Claude Code, git, `jq` and a Mermaid preview if any are missing. Leave the rest.

### Step 1. Create the `jig` repo

Unzip the files into a folder, keeping the layout. Then, from that folder (zsh):

```zsh
git init -b main
git add .
git commit -m "Jig v0.1"
git tag v0.1
```

Expected: one commit on `main` and a tag `v0.1`. Push to a private GitHub repo if you want the backup.

### Step 2. Test the hooks, then link the plugin

From the `jig` repo (zsh). The first command needs `jq` and `git`, changes nothing outside a temporary folder, and should end with `0 failed`:

```zsh
bash hooks/test-hooks.sh
ln -s ~/dev/jig ~/.claude/skills/jig
claude plugin details jig@skills-dir
```

Expected from the last command: two skills (`grill`, `run`), four agents and one PreToolUse hook set.

The secret gate acts in every repo as soon as the plugin loads. From then on, any commit or push that Claude runs is refused if gitleaks finds a possible secret, or if gitleaks or jq is missing.

To undo, run `rm ~/.claude/skills/jig`. That removes only the link, not the repo.

Start a new Claude Code session and confirm `/jig:run` and `/jig:grill` appear when you type `/jig`.

### Step 2b. Create a specs repo and tell Jig about it

Create a private repo for Jig's records, clone it, and give it a README on `main`. Then copy the config template and set the path:

```zsh
mkdir -p ~/.jig
cp ~/dev/jig/templates/config.json ~/.jig/config.json
```

Edit `~/.jig/config.json` so each name points at a local clone. Remove any you do not use. Jig never creates or clones a specs repo for you.

### Step 3. Pick a small first project and write the brief

Choose something you would use, that fits in two or three segments, runs locally, and has no hardware and no hosting. A project that is too big will hide whether the workflow or the project is the problem.

Create the project repo with one commit on `main`. In that folder, run `/jig:run`. The first run asks which specs repo to use, the slug, whether the repo is `new` or `existing`, and who merges. It then sets up the worktree, writes `brief.md` into the project's specs folder, and gives you its path. Fill it in. One page. Gaps are fine.

Check the code repo afterwards: `git status` should print nothing.

### Step 4. Slice 1: grilling for the spec

Start a fresh session in the project folder and run `/jig:run` to begin grilling. It gives you the paths of `decision-map.md` (in the specs folder) and `decision-current.md` (in `~/.jig/work/<slug>/`) to open in a Mermaid preview.

Answer until it writes `spec.md`. Then judge it yourself: did it ask what mattered, were the recommendations long enough, did the map help, how long did it take? Write the answers down.

### Step 5. Slice 2: spec review and your first gate

Fresh session, `/jig:run`. The business and security reviewers critique the spec in parallel and you get the gate. If a critique finds nothing you had not already seen, sharpen that reviewer's file in `agents/`.

On approval you are given a commit command to run on the specs branch. Your commit is the record of approval. The orchestrator then pushes `jig/<slug>` and opens the project's specs pull request.

### Step 6. Slice 3: grilling for the plan, then the plan gate

Two more runs: one for plan grilling, one for the review and gate. Check that the plan answers every standard, lists every dependency, and that each segment has a specific file list. Vague file lists make the scope lock meaningless.

### Step 7. Slice 4: segment zero and `check.sh`

Segment zero is the scaffold: project template, `check.sh`, pre-commit hooks, `.env.example`, README skeleton. Watch this one closely. Before approving, confirm `check.sh` fails when it should by breaking a test on purpose and running it yourself.

In an `existing` repo, segment zero is a baseline instead: the orchestrator runs the repo's own check on `main`, and nothing is built until it passes.

### Step 8. Slices 5 and 6: one real segment, with the hooks live

Run segment one. This is the first time the Builder, Tester, scope lock and branch protection all operate together. Count the attempts.

Then test the locks deliberately. In a session in the project folder, ask Claude to commit on `main`, to commit in the specs repo's main checkout with `git -C`, and to edit a code file itself, ask the `jig:builder` subagent to edit a file outside its scope, and ask it to edit one of the segment's test files. All five should be refused with a "jig" message. If any goes through, the hooks are not registered correctly.

### Step 9. Finish the project, then write the retro

Run the remaining segments. Then copy `templates/retro.md` to `~/.jig/retros/<project>.md` and fill it in honestly. It stays local. Only the change it leads to goes into the jig repo.

### Step 10. One change, new tag, second project

Pick the one change the retro points to. Make it, bump `version` in `.claude-plugin/plugin.json`, tag it, and run a second small project before changing anything else.

### When a piece stalls

1. Note what you asked for, what happened and what you expected.
2. Fix the file in the `jig` repo.
3. Start a fresh session so the change loads.
4. Retry the same stage. The state file means you lose nothing.
5. Commit the fix with a message that says what stalled.

## 6. Worked examples

These are illustrations of what each piece should look like, using an imaginary weekly reflection tool. They are not output from a real run.

### A brief

> **What I want:** A small local app where I set goals on Monday and reflect on Friday.
> **Why:** I lose track of what I meant to do each week and never look back at what got in the way.
> **Done looks like:** I can enter up to three goals and an expected obstacle for each. On Friday I can mark each goal and note what blocked me. I can see past weeks.
> **Constraints:** Runs on my machine. No account, no hosting.
> **Out of scope:** Reminders, sharing, mobile.
> **Unknowns:** Whether it needs a UI or a command line is enough.

### One grilling question

> **Question 4 of about 12: where does a week's data live?**
>
> *Why now:* the answer decides whether past weeks can be searched, which your brief lists under done.
>
> **Option A: one markdown file per week.** Readable in any editor and easy to back up. Searching across weeks means reading every file, and the format can drift.
>
> **Option B: SQLite.** One file, queryable, and it is the default in your data standard. You need a tool to look inside it, and the format is not readable by eye.
>
> **Option C: both.** SQLite as the store with an export to markdown. Most flexible, and twice the code for a tool this size.
>
> **Recommendation: B.** "See past weeks" is a query, your standard already defaults to SQLite, and an export can be added later without changing the store.
>
> **What would change this:** if you want to edit entries by hand in an editor, choose A.

Say "quick" and the same question arrives as two lines.

### The decision map after that question

```mermaid
flowchart TD
  A[Weekly reflection tool] --> B[Interface: web UI]:::done
  A --> C[Data: SQLite]:::done
  A --> D[Stack]:::open
  B --> E[State handling]:::open
  C --> F[Backup]:::current
  classDef done fill:#d5f0e3,stroke:#0f6e56
  classDef current fill:#faeeda,stroke:#854f0b
  classDef open fill:#f1efe8,stroke:#5f5e5a
```

Green is settled, amber is the question being asked, grey is still open.

### A plan's segment list

| # | Segment | Done when | Code it may touch | Tests it may touch |
|---|---|---|---|---|
| 0 | Scaffold | `check.sh` passes on an empty project | Whole repo except `tests/` | `tests/` |
| 1 | Goals for a week | A week with up to three goals can be saved and read back | `src/goals/` | `tests/goals/` |
| 2 | Friday reflection | Each goal can be marked and given a blocker note | `src/reflection/` | `tests/reflection/` |
| 3 | Past weeks | Earlier weeks are listed newest first and can be opened | `src/history/` | `tests/history/` |

The last two columns are what the scope lock checks against: the builder may only touch the first, and the tester only the second.

### A reviewer's critique of a spec

> 1. **Gap.** "See past weeks" has no acceptance criterion. How many weeks, in what order?
> 2. **Contradiction.** The brief says no account, but criterion 6 mentions "the user's profile".
> 3. **Untestable.** "Reflection should feel quick" cannot be checked. Suggest "a reflection can be completed in under two minutes".
> 4. **Standard not answered.** Backup is not mentioned.

Four short, specific findings. A critique that only says "looks good" means that reviewer's instructions need work.

### What you see at a gate

> **Spec gate.** The spec has 9 acceptance criteria, 4 non-goals and 3 assumptions. The panel raised 4 findings, 3 fixed and 1 left for you: whether backup matters for a local tool. Approve, send back, or stop?

## 7. Keeping token use down

Most waste comes from four places: long conversations, rework, agents reading more than they need, and loops that do not stop. Each has a direct fix.

**Files are the memory, not the conversation.**
Every stage ends by writing its result to a file. Start a fresh session for the next stage and point it at the files. A long conversation carries everything said so far on every turn, which is how one deep session hits a usage limit.

**Spend on the spec and plan, save on the build.**
An hour of grilling is cheap next to a segment built on a wrong assumption and thrown away. Rework is the largest cost in the whole flow.

**Match the model to the job.**
Use the strongest model where judgement matters: grilling, planning, review. Use a cheaper one for mechanical work: scaffolding, writing tests from clear criteria, docs. A subagent definition can name its own model.

**Give subagents a tight handover.**
A subagent starts with no context, so a vague handover makes it read the whole repo. Give it the segment's done-when, the file list and the two or three standards that apply. Nothing else.

**Tools before agents.**
`check.sh` answers "does it pass?" for free. Never ask a model to judge something a script can.

**Keep always-loaded instructions short.**
Standards are separate files so that only the relevant ones are read. Do not copy them into `CLAUDE.md`.

**Make outputs quiet.**
A passing check should print one line. Long logs pasted into the conversation are paid for on every later turn.

**Cap loops and interrupt early.**
Three tries, then stop. If you can see an agent heading the wrong way, interrupt it. Waiting to see how it ends costs more than restarting with a better instruction.

**Keep segments small.**
A small segment fits in one fresh session, fails cheaply and reviews quickly.

**Measure it.**
After each stage, note the session's usage in the run log. Claude Code has commands for showing usage and for clearing or compacting a conversation. Check `/help` for the exact names in your version. Without numbers, you are guessing where the cost is.

## 8. Getting better at this

The workflow is the smaller half. The larger half is how you use it. Five habits to practise:

1. **Write the brief before opening Claude.** Thinking in the brief is free. Thinking out loud in a session is not.
2. **Decide at gates, do not explore.** A gate is approve, change or stop. If you find yourself redesigning at a gate, send it back to grilling.
3. **Say what done looks like.** Every instruction you give should end with how you will know it worked.
4. **Read the diff, not the summary.** An agent's description of what it did is not evidence. The diff and the check result are.
5. **One change at a time.** When something goes wrong, change one thing in the workflow and run again. Several changes at once teach you nothing.

After each project, the retro asks for your three most expensive moments. Over a few projects those answers become your personal list of what to watch for, and that list is worth more than any generic advice.

## 9. How the workflow changes over time

- **Version it.** Tag the `jig` repo: `v0.1` now, a new tag for each change. Each project's retro records which version it used.
- **Keep a changelog.** One line per version: what changed and which retro prompted it.
- **One change per version.** Then run a project on it before changing anything else.
- **Changes need evidence.** A change comes from a retro, not from a new idea. New ideas go in `PARKED.md` with the trigger for bringing them back.
- **Compare like with like.** The retro scorecard uses the same measures every time, so you can tell whether a change helped.
- **Rollback is a tag.** If a version is worse, check out the previous tag and start a fresh session.

The rule that protects all of this: **no new version until a project has finished on the current one.**
