# Jig

A workflow that takes a brief for a new project and runs it through the stages of software engineering to a working result. One orchestrator runs the stages. Single-purpose agents do the work. A human decides at every gate.

Status: draft. Packaged as a Claude Code plugin. It runs on new projects and on existing repos, including ones you do not own, because it adds nothing to the code repo. It runs in Claude Code first, and the definitions here are plain markdown so they can be ported to other tools later.

## Layout

| Path | What it holds |
|---|---|
| `GETTING-STARTED.md` | Start here: setup, step by step, examples, token habits |
| `workflow/overview.md` | Stages, outputs, gates and exits |
| `workflow/guardrails.md` | What agents may and may not do, and how each rule is enforced |
| `standards/` | One file per topic that every project must answer |
| `.claude-plugin/` | Plugin manifest (`plugin.json`, holds the version) and a local marketplace |
| `skills/` | `run` (orchestrator, `/jig:run`) and `grill` (grilling for spec and plan, `/jig:grill`) |
| `agents/` | Subagents, loaded as `jig:builder`, `jig:tester`, `jig:writer` and the review panel: `jig:code-reviewer`, `jig:test-reviewer`, `jig:business-reviewer`, `jig:security-reviewer` |
| `hooks/` | `hooks.json`, the secret gate, scope lock, branch protection and deployed-environment guard, the registry tools (`where.sh`, `start-project.sh`), and their tests |
| `templates/` | Brief, retro, per-project settings and state, local config and gitleaks templates |
| `CHANGELOG.md` | One line per version |
| `PARKED.md` | Ideas deliberately left for later |

## Install

For development, link the repo into your skills folder. Claude Code loads it as `jig@skills-dir`, and edits in the repo take effect in the next session:

```zsh
ln -s ~/dev/jig ~/.claude/skills/jig
claude plugin list        # expect jig@skills-dir, loaded
```

To install a fixed copy instead, add the repo as a marketplace and install from it:

```zsh
claude plugin marketplace add ~/dev/jig
claude plugin install jig@jig-local
```

The hooks need `jq` and gitleaks. The secret gate acts in every repo: it refuses any commit or push that Claude runs when gitleaks finds a possible secret. The other hooks act only in code repos registered in `~/.jig/projects.json`, and branch protection also in your specs repos.

Then name your specs repos in `~/.jig/config.json`, starting from `templates/config.json`.

## How the pieces fit

- **Workflow** says what happens and in what order.
- **Guardrails** are rules the orchestrator enforces on every stage.
- **Standards** are a checklist. Design and plan must answer every item, even if the answer is "not needed, because...". Review checks the work against them.

## What never goes in this repo

This repo holds only the workflow: its docs, standards, roles, hooks and templates. Briefs, specs and other project records live in a specs repo. Run notes and retros live in `~/.jig/retros/` on your machine, outside every repo. A retro leads to a change here, recorded in `CHANGELOG.md` with the reason, but the retro itself stays local.

## Where a project's files live

The code repo stays exactly as its owners keep it: Jig commits only the code a segment's plan allows. Records of how it was built live in a separate specs repo, one folder per project, on the branch `jig/<slug>`, reviewed through one pull request per project:

| Path in the specs repo | What it holds |
|---|---|
| `jig/<slug>/project.json` | Settings: `code_repo`, `mode` (`new` or `existing`), `merge` (`self` or `others`), `check`, `conventions` |
| `jig/<slug>/brief.md` | Your brief |
| `jig/<slug>/spec.md` | The agreed spec |
| `jig/<slug>/plan.md` | Design notes and the ordered list of segments |
| `jig/<slug>/decision-map.md` | The grilling decision tree, as a Mermaid diagram |
| `jig/<slug>/adr/` | One short decision record per major choice |
| `jig/<slug>/reviews/`, `runs/` | Reviewer reports and the run log |
| `jig/<slug>/state.json` | Stage, segment, attempts, history |

Your local `~/.jig/` holds the rest, never committed: `config.json` (your specs repos), `projects.json` (which code repo belongs to which specs folder), and `work/<slug>/` (the specs worktree, plus transient files such as the segment scope).

## Principles

1. If a tool can check it, a tool checks it. Agents only read the result.
2. One agent, one job, one named output.
3. Nothing merges, deploys or spends money without a human decision, and nothing that looks like a secret leaves the machine.
4. Every project can be parked, resumed or retired cleanly.

## Name

A jig is a workshop tool that holds the work and guides the cut, so every piece comes out right. It does not do the cutting. That is the orchestrator's job here: it never writes code, it holds everything in position.

## Credit

The grilling approach is inspired by Matt Pocock's grill-me skill. The skill here is written from scratch.
