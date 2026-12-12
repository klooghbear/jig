# Plan: <project name>

Status: draft
Workflow version: <"version" from <jig>/.claude-plugin/plugin.json>
Spec: `docs/spec.md`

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

## Check script

What `./check.sh` runs, in order.

## Segments

| # | Segment | Done when | Files it may touch | Criteria covered |
|---|---|---|---|---|
| 0 | Scaffold | `./check.sh` passes on an empty project | `*` | |
| 1 | | | | |

"Files it may touch" is written to `.workflow/scope.txt` when the segment starts: one glob per line, a trailing `/` meaning everything under that folder. "Criteria covered" refers to acceptance criteria numbers in the spec. Every criterion must be covered by some segment.

## End-to-end journeys

The few user journeys that get an end-to-end test.

## Risks and unknowns
