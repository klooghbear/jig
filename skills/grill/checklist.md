# Grilling checklist

Standards live in `<jig>/standards/`. Read a file when its topic comes up, not before.

A topic is covered when it has a decision, or an explicit "not needed, because...".

## Spec mode

What is being built and how you will know it is done. No technical choices yet.

| Topic | What must be settled |
|---|---|
| Purpose | Who uses it and what problem it solves |
| Scope | What is in |
| Non-goals | What is deliberately out |
| Acceptance criteria | Numbered, each checkable |
| Interface | How a person uses it: web UI, command line, API, something else |
| Data | What it stores, how long, how private. Whether any of it is household or personal data |
| Other systems | Anything it must talk to, and what access each needs |
| Where it runs | Local only, or reachable from elsewhere |
| Constraints | Stack preferences, budget, deadline |
| Risks | What could make this harder than it looks |

## Plan mode

How it gets built. Every row must be answered.

| Topic | Standards file | What must be settled |
|---|---|---|
| Architecture | `docs-and-decisions.md` | Shape of the system, drawn. Decision record required |
| Stack and template | `repo-and-conventions.md` | Which template, which frameworks |
| Data | `data.md` | Store, schema outline, migrations, backup |
| Secrets and config | `secrets.md` | Every secret and config value, and where each lives |
| Security | `security.md` | Input validation, authentication, every system-to-system credential and its scope |
| Hosting and cost | `hosting-and-cost.md` | Where it runs. Any paid resource, with expected monthly cost |
| Error handling | `error-handling.md` | Outbound calls and their breakers. Error shape. What is logged and monitored |
| UI | `ui.md` | Framework, state approach, accessibility. Skip if there is no UI |
| Testing | `testing.md` | Which test levels apply, and the few end-to-end journeys |
| Checks | `ci-cd.md` | What `check.sh` runs. Whether GitHub Actions is used |
| Dependencies | `workflow/guardrails.md` | Every package the build may add, by name |
| Docs | `docs-and-decisions.md` | Which decision records are needed |
| Segments | `workflow/overview.md` | Ordered list. Segment zero is the scaffold, or in `existing` mode the baseline. Each has a done-when and a file list |

`workflow/` files live in `<jig>/workflow/`.

## Sizing segments

- A segment should be reviewable in one sitting and buildable in one fresh session.
- Each delivers something checkable on its own.
- If a file list needs more than two or three folders, the segment is probably two segments.
