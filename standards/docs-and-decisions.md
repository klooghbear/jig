# Docs and decisions

## Decision records

- Live in the project repo at `docs/adr/`, one short file per decision.
- Required for: architecture shape (monolith or services), database, hosting, any paid resource, any global state store, authentication approach.
- Decisions that apply to every project live in this repo, in the relevant standards file.

Each record has four parts:

1. **Context.** What needed deciding and why now.
2. **Options.** What was considered.
3. **Decision.** What was chosen and why.
4. **Consequences.** What this rules out or makes harder.

## Project docs

| File | Written by | When |
|---|---|---|
| `README.md` | Writer | Skeleton in segment zero, finished at Wrap up |
| `docs/spec.md` | Clarifier | Clarify |
| `docs/decision-map.md` | Clarifier, Planner | During grilling |
| `docs/plan.md` | Planner | Design and plan |
| `docs/adr/` | Planner | Design and plan, and when a decision changes |
| `docs/runs/` | Every agent | After each stage |

## Rules

- A README must let a stranger install, configure and run the project.
- REST APIs are documented from the code, not by hand, where the stack supports it.
- Docs change in the same pull request as the behaviour they describe.
