# Workflow overview

Every project runs the full flow. A lighter track for tiny projects is parked (see `PARKED.md`).

## Stages

| # | Stage | Agent | Output | Done when |
|---|---|---|---|---|
| 0 | Brief | You | Goal, constraints, what done looks like | Written down |
| 1 | Clarify | Grilling skill, spec mode | `spec.md`, `decision-map.md` | Decisions and adversarial sweep done, "Open questions: None", every acceptance criterion is testable, negative criteria and non-goals listed |
| 2 | Spec review | Panel: business, security | Critiques of the spec | Panel verdict attached to the spec |
| 3 | **Gate: spec** | You | Approve, changes, or stop | |
| 4 | Design and plan | Grilling skill, plan mode | `plan.md`, decision records | Decisions and adversarial sweep done, every standard answered, threat model and traceability complete, work split into ordered segments, each with its own done-when |
| 5 | Plan review | Panel: code, testing, business, security | Critiques of the plan | Panel verdict attached to the plan |
| 6 | **Gate: plan** | You | Approve, changes, or stop | |
| 7 | Segment loop | Builder, Tester, full panel | One merged pull request per segment | No segments left |
| 8 | Wrap up | Writer | Working project, README, lessons | Lessons fed back into this repo |

Records (brief, spec, plan, decision map, decision records, reviews, run log, state) live in the project's folder in a specs repo, `jig/<slug>/`, on the branch `jig/<slug>`. The code repo gets only the code. See "Where a project's files live" in the README.

## Clarify and planning work by grilling

The grilling skill interviews you until both sides share the same picture and nothing is ambiguous. It has two modes: spec mode for Clarify and plan mode for Design and plan. Each mode runs two passes: real decisions one at a time, then an adversarial sweep of short probes in numbered batches (permission boundaries, data states, failure modes, races, abuse cases; in plan mode also injection, SSRF, per-object authorisation, secrets, migrations). A spec or plan cannot be written while a decision, probe or contradiction is open.

- Decisions are walked as a tree. Each answer opens the decisions that depend on it.
- Every question follows the same layout:
  1. The question, and why it has to be decided now.
  2. Two or three options, each with what it means in practice, what it costs and what it rules out.
  3. A recommendation, with reasoning tied to the standards and earlier answers.
  4. What would change the recommendation.
- Say "quick" to get a short version of a question you already have a view on.
- The decision map is kept as a Mermaid diagram and updated after each answer, so a session can stop and resume without re-asking.
- Options are drawn only when the decision has a shape (structure, flow, layout).
- Grilling walks the full standards checklist, so no topic is skipped.

## How it is invoked

You run one command in the code repo that loads the orchestrator skill. It finds the project's records through the local registry, reads the state file, works out the next stage, and either loads the grilling skill in the same conversation or launches a subagent. It stops at every gate. Running the command again resumes from the state file.

## Segment loop

Runs once per segment in the plan. Segment zero is always the same: in a new project, repo scaffold, pipeline and conventions; in an existing repo, a baseline that confirms the repo's own check passes on `main`.

1. **Build.** Builder writes small commits on a feature branch.
2. **Test.** Tester writes tests that prove the segment's done-when.
3. **Checks pass?** Orchestrator decides from tool results. A fail returns to Build.
4. **Review panel.** Code, testing, business and security reviewers run in parallel; the orchestrator cross-checks their reports. A Must fix or a security finding of Medium or above returns to Build. After three failed attempts the orchestrator stops and brings it to you, or rolls back to plan grilling if a security finding is still open.
5. **Gate: pull request.** You approve, ask for changes, or stop. When others merge (`merge: others`), approving opens the pull request for their review, and the next segment starts from `main` without waiting unless the plan says it depends on this one.
6. **Segments left?** Orchestrator decides. Yes starts the next segment. No moves to Wrap up.

## Review panel

| # | Member | Model | Spec gate | Plan gate | Segment |
|---|---|---|---|---|---|
| 1 | Orchestrator: routes context, runs checks, cross-checks for contradictions, enforces the verdict | session | yes | yes | yes |
| 2 | `jig:code-reviewer`: quality, modularity, error handling, adherence to the plan | Sonnet 5.5 | | yes | yes |
| 3 | `jig:test-reviewer`: coverage, edge cases, one test per acceptance criterion | Sonnet 5.5 | | yes | yes |
| 4 | `jig:business-reviewer`: fit to the brief and spec, user flows, scope | Sonnet 5.5 | yes | yes | yes |
| 5 | `jig:security-reviewer`: adversarial vulnerability analysis, with a veto | Opus 5.5 | yes | yes | yes |

## Contradiction rollback

Whenever two decided things cannot both be true, the flow halts and goes back to the grilling that preceded the failing step: spec work to spec grilling; plan, build, test and review work to plan grilling, which goes on to spec grilling if the spec itself is wrong.

## Gate exits

Every gate has the same three exits:

| Exit | What happens |
|---|---|
| Approve | You commit the records on the specs branch, the orchestrator pushes it to the project's specs pull request, and the flow continues |
| Changes | The work returns to the stage that produced it |
| Stop | The project is parked with its state saved, and can resume later |

## Project end states

| State | Meaning |
|---|---|
| Done | Wrap up finished, project in use |
| Parked | Stopped at a gate, state saved, resumable |
| Retired | Data exported, cloud resources torn down, repo archived |
