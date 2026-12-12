# Docs and decisions

## Decision records

- Live in the project's specs folder at `jig/<slug>/adr/`, one short file per decision. They record how the project was built, so they sit with the spec and plan, not in the code repo.
- Required for: architecture shape (monolith or services), database, hosting, any paid resource, any global state store, authentication approach.
- Decisions that apply to every project live in this repo, in the relevant standards file.

Each record has four parts:

1. **Context.** What needed deciding and why now.
2. **Options.** What was considered.
3. **Decision.** What was chosen and why.
4. **Consequences.** What this rules out or makes harder.

## Project docs

The code repo holds the docs its users need. The specs repo holds the records of how it was built.

| File | Where | Written by | When |
|---|---|---|---|
| `README.md` | Code repo | Writer | Skeleton in segment zero, finished at Wrap up |
| `brief.md` | Specs, `jig/<slug>/` | You | Before Clarify |
| `spec.md` | Specs, `jig/<slug>/` | Grilling, spec mode | Clarify |
| `decision-map.md` | Specs, `jig/<slug>/` | Grilling | During grilling |
| `plan.md` | Specs, `jig/<slug>/` | Grilling, plan mode | Design and plan |
| `adr/` | Specs, `jig/<slug>/` | Grilling, plan mode | Design and plan, and when a decision changes |
| `reviews/`, `runs/` | Specs, `jig/<slug>/` | Orchestrator | After each stage |

## Rules

- A README must let a stranger install, configure and run the project.
- REST APIs are documented from the code, not by hand, where the stack supports it.
- Docs change in the same pull request as the behaviour they describe.
