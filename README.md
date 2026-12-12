# Jig

A workflow that takes a brief for a new project and runs it through the stages of software engineering to a working result. One orchestrator runs the stages. Single-purpose agents do the work. A human decides at every gate.

Status: draft. Packaged as a Claude Code plugin. Scope is new projects only. It runs in Claude Code first, and the definitions here are plain markdown so they can be ported to other tools later.

## Layout

| Path | What it holds |
|---|---|
| `GETTING-STARTED.md` | Start here: setup, step by step, examples, token habits |
| `workflow/overview.md` | Stages, outputs, gates and exits |
| `workflow/guardrails.md` | What agents may and may not do, and how each rule is enforced |
| `standards/` | One file per topic that every project must answer |
| `.claude-plugin/` | Plugin manifest (`plugin.json`, holds the version) and a local marketplace |
| `skills/` | `run` (orchestrator, `/jig:run`) and `grill` (grilling for spec and plan, `/jig:grill`) |
| `agents/` | Subagents, loaded as `jig:reviewer`, `jig:builder`, `jig:tester`, `jig:writer` |
| `hooks/` | `hooks.json` plus the scope lock, branch protection, deployed-environment guard, and their tests |
| `templates/` | Brief and retro templates |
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

The hooks need `jq` and gitleaks. The secret gate acts in every repo: it refuses any commit or push that Claude runs when gitleaks finds a possible secret. The other hooks only act in projects that have a `.workflow/` folder.

## How the pieces fit

- **Workflow** says what happens and in what order.
- **Guardrails** are rules the orchestrator enforces on every stage.
- **Standards** are a checklist. Design and plan must answer every item, even if the answer is "not needed, because...". Review checks the work against them.

## What never goes in this repo

This repo holds only the workflow: its docs, standards, roles, hooks and templates. Briefs, specs and other project files live with each project. Run notes and retros live in `~/.jig/retros/` on your machine, outside every repo. A retro leads to a change here, recorded in `CHANGELOG.md` with the reason, but the retro itself stays local.

## Per-project files

Each project repo holds only what is specific to it:

| Path | What it holds |
|---|---|
| `docs/spec.md` | The agreed spec |
| `docs/plan.md` | Design notes and the ordered list of segments |
| `docs/decision-map.md` | The grilling decision tree, as a Mermaid diagram |
| `docs/adr/` | One short decision record per major choice |
| `docs/runs/` | Run log: what each stage did and why |

## Principles

1. If a tool can check it, a tool checks it. Agents only read the result.
2. One agent, one job, one named output.
3. Nothing merges, deploys or spends money without a human decision, and nothing that looks like a secret leaves the machine.
4. Every project can be parked, resumed or retired cleanly.

## Name

A jig is a workshop tool that holds the work and guides the cut, so every piece comes out right. It does not do the cutting. That is the orchestrator's job here: it never writes code, it holds everything in position.

## Credit

The grilling approach is inspired by Matt Pocock's grill-me skill. The skill here is written from scratch.
