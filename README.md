# Jig

A workflow that takes a brief for a new project and runs it through the stages of software engineering to a working result. One orchestrator runs the stages. Single-purpose agents do the work. A human decides at every gate.

Status: draft. Scope is new projects only. It runs in Claude Code first, and the definitions here are plain markdown so they can be ported to other tools later.

## Layout

| Path | What it holds |
|---|---|
| `GETTING-STARTED.md` | Start here: setup, step by step, examples, token habits |
| `workflow/overview.md` | Stages, outputs, gates and exits |
| `workflow/guardrails.md` | What agents may and may not do, and how each rule is enforced |
| `standards/` | One file per topic that every project must answer |
| `skills/` | `jig-run` (orchestrator) and `jig-grill` (grilling for spec and plan) |
| `agents/` | Subagents: `jig-reviewer`, `jig-builder`, `jig-tester`, `jig-writer` |
| `hooks/` | Scope lock, branch protection, deployed-environment guard, and their tests |
| `templates/`, `retros/` | Brief template, retro template and finished retros |
| `install.sh` | Copies skills, subagents, hooks and standards into `~/.claude/` |
| `CHANGELOG.md` | One line per version |
| `PARKED.md` | Ideas deliberately left for later |

## How the pieces fit

- **Workflow** says what happens and in what order.
- **Guardrails** are rules the orchestrator enforces on every stage.
- **Standards** are a checklist. Design and plan must answer every item, even if the answer is "not needed, because...". Review checks the work against them.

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
3. Nothing merges, deploys or spends money without a human decision.
4. Every project can be parked, resumed or retired cleanly.

## Name

A jig is a workshop tool that holds the work and guides the cut, so every piece comes out right. It does not do the cutting. That is the orchestrator's job here: it never writes code, it holds everything in position.

## Credit

The grilling approach is inspired by Matt Pocock's grill-me skill. The skill here is written from scratch.
