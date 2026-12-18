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
| Actors and permissions | Every kind of user or system that touches it, and what each may see and do. Who must be refused |
| Constraints | Stack preferences, budget, deadline |
| Risks | What could make this harder than it looks |

### Spec sweep areas

Probed in numbered batches after the decisions (see "Pass 2" in `SKILL.md`). Each ends with a result in the spec.

| Area | Probe for |
|---|---|
| Permission boundaries | Each actor trying to see or change what is not theirs: another customer's data, another role's actions, unauthenticated access, an expired subscription |
| Data states | Empty, first use, one item, very many, duplicate, stale, malformed, partly written, deleted, restored |
| Lifecycle | Every state a record or request can be in, how it moves between them, and what cannot happen |
| Failure modes | Each other system down, slow, returning garbage or returning something huge. What the user sees, and what is kept |
| Concurrency | Two people or two jobs acting on the same thing at once. Retries and repeats |
| Abuse cases | What a malicious user, a careless user or a scraper would try, and what must stop them |
| Privacy and retention | Personal or customer data, who can export it, when it is deleted, what is logged |
| Existing behaviour | `existing` mode: what users rely on today that this must not break or change |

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
| Threat model | `security.md` | Trust boundaries, every entry point, and for each its authentication, authorisation and input validation. Each abuse case from the spec mapped to a mitigation and a test |
| Traceability | `testing.md` | Every acceptance criterion, including the negative ones, mapped to a segment and a test |
| Segments | `workflow/overview.md` | Ordered list. Segment zero is the scaffold, or in `existing` mode the baseline. Each has a done-when and a file list |

`workflow/` files live in `<jig>/workflow/`.

### Plan sweep areas

| Area | Probe for |
|---|---|
| Injection and parsing | Every place input reaches a query, a shell, a template, a file path, a parser or a deserialiser |
| Outbound requests | Every URL or host the system fetches: who controls it, SSRF to internal addresses, redirects, size and time limits |
| Authorisation per object | Every read and write by id: how ownership is checked, so one customer cannot reach another's object by changing an id |
| Secrets and credentials | Where each lives, who can read it, its scope, rotation, and that none reach logs, errors or the client |
| Partial failure | What is left behind when a step fails halfway, and how it is retried or cleaned up. Idempotency |
| Races and ordering | Concurrent writers, check-then-act gaps, background jobs overlapping, unique constraints |
| Migrations and rollback | Schema and data changes on a populated database, how long they lock, how to undo them |
| Scale and limits | Expected volumes, the slowest query, pagination, rate limits, memory caps |
| Dependencies | Each new package: maintained, licence, known vulnerabilities, what it can reach |
| Release | `existing` mode: how it ships without breaking current users. Flags, defaults, backwards compatibility |

## Sizing segments

- A segment should be reviewable in one sitting and buildable in one fresh session.
- Each delivers something checkable on its own.
- If a file list needs more than two or three folders, the segment is probably two segments.
