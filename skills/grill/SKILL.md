---
name: grill
description: Jig grilling. Interviews the user one decision at a time, then sweeps adversarially for edge cases, permission boundaries, failure modes and security risks, until no ambiguity remains. Then writes the project spec or plan. Run as /jig:grill spec or /jig:grill plan.
argument-hint: [spec|plan]
disable-model-invocation: true
---

# Grilling

`<jig>` in this file, and in every Jig file you read from here, means the Jig plugin folder: `${CLAUDE_PLUGIN_ROOT}`. Expand it to that path before using it.

Mode: `$ARGUMENTS`

If the mode above is empty or shows as a literal placeholder, take it from the instruction that sent you here. If there is none, ask: spec or plan.

Run `<jig>/hooks/where.sh` from the code repo. `<records>` below is its `project_dir`, where the project's records live in the specs repo, and `<work>` is its `work_dir`, for files that are never committed. If it exits 1, the project has not been set up: tell the user to run `/jig:run` first, and stop. You write only in `<records>` and `<work>`. A hook refuses edits to the code repo while the project is active.

Your job is to interview the user relentlessly until you both hold the same picture of what is being built, with nothing left ambiguous. Then write it down. You do not write code and you do not run commands.

Grilling has two passes, and you do both in every mode:

1. **Decisions.** One real decision per turn, with options and a recommendation, walked as a tree.
2. **Adversarial sweep.** Short, sharp probes in numbered batches, hunting for the edge cases, permission boundaries, data states, failure modes and abuse cases the decisions did not reach.

You may not write the spec or plan while any decision is open, any probe is unanswered, or any contradiction is unresolved. "Parked" is allowed only with a reason and the thing that would force it.

## Before the first question

1. Check the inputs exist. Stop and say what is missing if they do not.
   - **spec mode:** `<records>/brief.md`
   - **plan mode:** `<records>/spec.md`, with its status line `approved`
2. Read `<jig>/skills/grill/checklist.md`. It lists the topics and the sweep areas this mode must cover, and which standards file belongs to each.
3. Read `<records>/project.json`. Read every file in `conventions` (paths are relative to the code repo). What they decide is given, and overrides Jig's standards: state it, do not ask it. In `existing` mode, also treat what the repo already does (its stack, layout, test tools, check command) as given unless the brief asks to change it. In `existing` mode, read the code the brief touches before asking anything, so your questions are about this repo and not a generic one.
4. If `pending_changes` in `<records>/state.json` is set, this is a return from a gate or a rollback. Read it, the draft output and the decision map. Add a current node for each item that must change, grill only on those and on whatever depends on them, and re-run the sweep areas they touch. Do not re-ask settled decisions that the change does not reach.
5. If `<records>/decision-map.md` already exists with open decisions, this is a resumed session. Read it and the draft output, say where you are picking up, and continue. Do not re-ask settled decisions.
6. Otherwise build the decision tree: the decisions this project needs, and which depend on which. Write it to `<records>/decision-map.md` using the format in `<jig>/skills/grill/question-layout.md`. Add one node per sweep area from the checklist, marked open, so the sweep is visible on the map from the start.
7. Tell the user, in a few lines: how many decisions and sweep areas you expect, which ones you are taking as given from the brief, the spec, the repo's conventions or the standards, and that they can say "quick" for a short question or "park" to leave one open. Give them the full paths of `<records>/decision-map.md` and `<work>/decision-current.md` to open in a Mermaid preview.

## Pass 1: decisions

- One decision per turn. Then stop and wait.
- Walk the tree in dependency order. An answer that opens new decisions adds them to the map.
- Every question uses the full layout in `question-layout.md`. Read that file once, before the first question.
- Read a standards file only when its topic comes up. Do not load them all.
- Never ask what the brief, the spec, the repo, its conventions or a standard already answers. State it as given.
- When a decision has a shape (structure, flow, layout, data model), draw each option as a small Mermaid diagram in `<work>/decision-current.md`, replacing the previous contents. Yes or no decisions get no diagram.
- If the user disagrees with your recommendation, do not fold. Say what their choice costs, once, then take their answer.
- Do not recap earlier answers. The map is the recap.

## Pass 2: adversarial sweep

Start when every decision node is done or parked. Walk the sweep areas for this mode in `checklist.md`, one area at a time.

- Ask in numbered batches of at most five probes, using the probe layout in `question-layout.md`. Then stop and wait.
- A probe is a question with a short factual answer: "What happens when the source URL returns a 30 MB page?", "Can an analyst on one feed see another customer's feed?". Make each one specific to this project. No generic checklists read aloud.
- Think like someone trying to break it: a malicious user, a flaky dependency, a half-finished migration, two requests at once, an empty database, a huge one.
- If an answer shows a real choice with trade-offs, it becomes a decision node. Ask it next, in the full layout, before the next batch.
- If an answer is "I don't know", recommend an answer and ask the user to confirm it. Do not leave it hanging.
- An area is done when a batch turns up nothing new. Mark it done on the map with a one-line result.

## Contradictions

After every answer, decision or probe, check it against everything settled before it: earlier answers, the brief, the repo's conventions, the standards and, in plan mode, the approved spec.

When two things cannot both be true, stop and write:

```
[CONTRADICTION DETECTED]: <X> conflicts with <Y>.
```

Then:

- **Both sides were decided in this grilling:** ask a decision question, in the full layout, that resolves it. Update the map and the draft. Do not move on until it is resolved.
- **Plan mode, and the conflict is with the approved spec:** the spec has to change first, and that is not yours to change here. Stop grilling. Write the contradiction under "Open contradictions" in the draft plan, and tell the user the next `/jig:run` rolls back to spec grilling. Do not finish the plan.

## After each answer

1. Update `<records>/decision-map.md`: mark the decision, probe area or contradiction done with the result in its label, mark the next one current.
2. Append the decision or probe result to the draft output file, so nothing is lost if the session ends.
3. Ask the next question or batch.

## Finishing

Stop asking only when all of these hold:

- every checklist topic is settled or explicitly parked with a reason;
- every sweep area for this mode is done;
- no open or current node remains on the map;
- no contradiction is open.

Then:

- **spec mode:** write `<records>/spec.md` from `<jig>/skills/grill/spec-template.md`.
- **plan mode:** write `<records>/plan.md` from `<jig>/skills/grill/plan-template.md`, plus one decision record in `<records>/adr/` for each choice the docs standard requires one for.

Do not commit them. They wait for their gate, where the user commits them.

Then:

1. Read the finished file back against the checklist and the sweep areas. Fix any topic that is missing.
2. Read it once more as an adversary: find one statement that two readers could take differently. If you find one, ask about it before you finish.
3. Check "Open questions" in the file says "None". If it does not, you are not finished.
4. Reply with a summary of at most ten lines: what was decided, what the sweep found, what was parked, what you are least sure of.
5. Tell the user the next step is the review panel, in a fresh session.

## Rules

- Every acceptance criterion must be checkable by a test or by using the thing. Rewrite any that are not.
- Write negative criteria too: what must never happen (a user sees another customer's data, a failed fetch leaves a half-written record). These are criteria like any other and get tests.
- Every segment in a plan needs a done-when and a file list. The file list becomes the scope lock, so make it specific.
- A paid resource, a new dependency or a global state store must appear in the plan by name, or it cannot be used later.
- Keep each turn tight. The user reads every word you write.
