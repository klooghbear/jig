# Plan: <project name>

Status: draft
Workflow version: <"version" from <jig>/.claude-plugin/plugin.json>
Spec: `spec.md`, next to this file in the specs repo
Mode: <new | existing, from project.json>

## Architecture

One Mermaid diagram of the parts and how they talk. Two or three sentences on why this shape.

## Standards

Every row answered. "Not needed, because..." is a valid answer.

| Topic | Answer | Decision record |
|---|---|---|
| Stack and template | | |
| Data | | |
| Secrets and config | | |
| Security | | |
| Hosting and cost | | |
| Error handling | | |
| UI | | |
| Testing | | |
| Checks | | |
| Docs | | |

## Threat model

One Mermaid diagram of the trust boundaries: what is outside, what crosses in, and where.

| Entry point | Who can reach it | Authentication | Authorisation per object | Input validation | Test |
|---|---|---|---|---|---|

| Abuse case (from spec) | Mitigation | Segment | Test |
|---|---|---|---|

## Failure handling

What the plan sweep settled: partial failure, retries, races, migrations and limits.

| Case | Handling | Segment |
|---|---|---|

## Traceability

Every acceptance criterion in the spec, including negative ones.

| Criterion | Segment | Test (name or description) |
|---|---|---|

## Secrets and config

| Name | What it is | Local source | Deployed source |
|---|---|---|---|

## Paid resources

| Resource | Why | Expected monthly cost |
|---|---|---|

Write "None" if there are none. Anything not listed here cannot be created later.

## Allowed dependencies

| Package | Why |
|---|---|

Anything not listed here is an escalation during the build.

## Check

What the check runs, in order, and where it lives. `new`: `./check.sh` in the code repo, created in segment 0. `existing`: the repo's own check command, recorded as `check` in `project.json`.

## Segments

| # | Segment | Done when | Code it may touch | Tests it may touch | Criteria covered |
|---|---|---|---|---|---|
| 0 | Scaffold (`new`) or Baseline (`existing`) | `new`: `./check.sh` passes on an empty project. `existing`: the check passes on current `main` | `new`: `*`, except the test folders. `existing`: none | `new`: the test folders, such as `tests/`. `existing`: none | |
| 1 | | | | | |

Add "Depends on: segment <N>" to a segment's done-when when it cannot start before that segment is merged. With `merge: others` the next segment otherwise starts from `main` without waiting.

"Code it may touch" and "Tests it may touch" are paths in the code repo. They are written to Jig's local `scope.txt` when the segment starts: one glob per line, a trailing `/` meaning everything under that folder, with each test glob marked `test:`. The builder may edit only the code paths and the tester only the test paths, so list every test file the segment needs under tests, including fixtures and colocated tests such as `*.test.ts`. "Criteria covered" refers to acceptance criteria numbers in the spec. Every criterion must be covered by some segment.

## Docs the writer may touch

`existing` mode only: the documentation files in the code repo that wrap-up may update. The writer can edit nothing else. In `new` mode the writer may edit `README.md`, `CHANGELOG.md` and `docs/`.

## End-to-end journeys

The few user journeys that get an end-to-end test.

## Open contradictions

Conflicts with the approved spec found while planning. Must say "None" before the plan goes to its gate. Anything here rolls the project back to spec grilling.

## Open questions

Must say "None" before the plan goes to its gate.

## Risks and unknowns
