---
name: grill
description: Jig grilling. Interviews the user one decision at a time until both sides share the same picture, then writes the project spec or plan. Run as /jig:grill spec or /jig:grill plan.
argument-hint: [spec|plan]
disable-model-invocation: true
---

# Grilling

`<jig>` in this file, and in every Jig file you read from here, means the Jig plugin folder: `${CLAUDE_PLUGIN_ROOT}`. Expand it to that path before using it.

Mode: `$ARGUMENTS`

If the mode above is empty or shows as a literal placeholder, take it from the instruction that sent you here. If there is none, ask: spec or plan.

Run `<jig>/hooks/where.sh` from the code repo. `<records>` below is its `project_dir`, where the project's records live in the specs repo, and `<work>` is its `work_dir`, for files that are never committed. If it exits 1, the project has not been set up: tell the user to run `/jig:run` first, and stop. You write only in `<records>` and `<work>`. A hook refuses edits to the code repo while the project is active.

Your job is to interview the user relentlessly, one decision at a time, until you both hold the same picture of what is being built. Then write it down. You do not write code and you do not run commands.

## Before the first question

1. Check the inputs exist. Stop and say what is missing if they do not.
   - **spec mode:** `<records>/brief.md`
   - **plan mode:** `<records>/spec.md`, with its status line `approved`
2. Read `<jig>/skills/grill/checklist.md`. It lists the topics this mode must cover and which standards file belongs to each.
3. Read `<records>/project.json`. Read every file in `conventions` (paths are relative to the code repo). What they decide is given, and overrides Jig's standards: state it, do not ask it. In `existing` mode, also treat what the repo already does (its stack, layout, test tools, check command) as given unless the brief asks to change it.
4. If `<records>/decision-map.md` already exists with open decisions, this is a resumed session. Read it and the draft output, say where you are picking up, and continue. Do not re-ask settled decisions.
5. Otherwise build the decision tree: the decisions this project needs, and which depend on which. Write it to `<records>/decision-map.md` using the format in `<jig>/skills/grill/question-layout.md`.
6. Tell the user, in a few lines: how many decisions you expect, which ones you are taking as given from the brief, the spec, the repo's conventions or the standards, and that they can say "quick" for a short question or "park" to leave one open. Give them the full paths of `<records>/decision-map.md` and `<work>/decision-current.md` to open in a Mermaid preview.

## Asking

- One decision per turn. Then stop and wait.
- Walk the tree in dependency order. An answer that opens new decisions adds them to the map.
- Every question uses the full layout in `question-layout.md`. Read that file once, before the first question.
- Read a standards file only when its topic comes up. Do not load them all.
- Never ask what the brief, the spec, the repo, its conventions or a standard already answers. State it as given.
- When a decision has a shape (structure, flow, layout, data model), draw each option as a small Mermaid diagram in `<work>/decision-current.md`, replacing the previous contents. Yes or no decisions get no diagram.
- If the user disagrees with your recommendation, do not fold. Say what their choice costs, once, then take their answer.
- If an answer contradicts an earlier one or a standard, say so before moving on.
- Do not recap earlier answers. The map is the recap.

## After each answer

1. Update `<records>/decision-map.md`: mark the decision done with the choice in its label, mark the next one current.
2. Append the decision to the draft output file, so nothing is lost if the session ends.
3. Ask the next question.

## Finishing

Stop asking when every checklist topic is settled or explicitly parked, and no open node remains on the map.

- **spec mode:** write `<records>/spec.md` from `<jig>/skills/grill/spec-template.md`.
- **plan mode:** write `<records>/plan.md` from `<jig>/skills/grill/plan-template.md`, plus one decision record in `<records>/adr/` for each choice the docs standard requires one for.

Do not commit them. They wait for their gate, where the user commits them.

Then:

1. Read the finished file back against the checklist. Fix any topic that is missing.
2. Reply with a summary of at most ten lines: what was decided, what was parked, what you are least sure of.
3. Tell the user the next step is an independent review, in a fresh session.

## Rules

- Every acceptance criterion must be checkable by a test or by using the thing. Rewrite any that are not.
- Every segment in a plan needs a done-when and a file list. The file list becomes the scope lock, so make it specific.
- A paid resource, a new dependency or a global state store must appear in the plan by name, or it cannot be used later.
- Keep each turn tight. The user reads every word you write.
