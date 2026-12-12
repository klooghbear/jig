# Stages

Do only the section for the current stage.

## Committing

A hook stops every agent, including you, from committing on `main`.

- **On `main`** (clarify, spec-gate, plan, plan-gate): you cannot commit. When a gate is approved, give the user the exact command to commit the approved docs, and wait for them to confirm before changing the stage. Their commit is the record of approval.
- **On a feature branch** (segment work, wrap-up): commit workflow bookkeeping yourself, meaning `.workflow/state.json`, `docs/runs/` and `docs/reviews/`, with a one-line message such as `Log segment 2`.
- Never commit `.workflow/scope.txt` or `docs/decision-current.md`. Both are in `.gitignore`.

## Starting a project

There is no `.workflow/` folder yet.

1. Check `docs/brief.md` exists. If not, tell the user to copy `<jig>/templates/brief.md` to `docs/brief.md`, fill it in, and run `/jig:run` again. Stop.
2. Check the folder is a git repository with at least one commit on `main`. If not, give the user the commands to run and stop. Do not run them.
3. Create `.workflow/state.json` with `stage` set to `clarify`, `status` set to `active`, and `workflow_version` from the `version` field of `<jig>/.claude-plugin/plugin.json`.
4. Create `docs/runs/` and `docs/reviews/`.
5. Add `.workflow/scope.txt` and `docs/decision-current.md` to `.gitignore`.
6. Tell the user the project is set up and that the next `/jig:run` starts grilling. Stop.

## clarify

1. Read `<jig>/skills/grill/SKILL.md` and follow it in **spec mode**. If `pending_changes` is set, this is a return from the gate: grill only on what must change.
2. When `docs/spec.md` is written, set `stage` to `spec-gate`, clear `pending_changes`, log, and stop.

## spec-gate

1. Hand to `jig:reviewer`:

   > Spec review. Inputs: `docs/brief.md`, `docs/spec.md`. Follow the spec review section of your instructions and report in your standard format.

2. Save the report to `docs/reviews/spec.md`.
3. Run the gate. Lead with the reviewer's verdict and its "Must fix" findings.
4. On **approve:** set the spec's status line to `approved` and set `stage` to `plan`. Then give the user the command to commit `docs/`, `.workflow/state.json` and `.gitignore` on `main`, and wait for them to confirm.
   On **changes:** set `pending_changes` to what must change, set `stage` to `clarify`.

## plan

1. Read `<jig>/skills/grill/SKILL.md` and follow it in **plan mode**. If `pending_changes` is set, grill only on what must change.
2. When `docs/plan.md` is written, set `segments_total` from its segments table, set `stage` to `plan-gate`, clear `pending_changes`, log, and stop.

## plan-gate

1. Hand to `jig:reviewer`:

   > Plan review. Inputs: `docs/spec.md`, `docs/plan.md`, `docs/adr/`. Follow the plan review section of your instructions and report in your standard format.

2. Save the report to `docs/reviews/plan.md`.
3. Run the gate. Call out every paid resource and every allowed dependency by name, since approving the plan approves those.
4. On **approve:** set the plan's status line to `approved`, set `segment` to `0`, `attempts` to `0` and `stage` to `segment`. Then give the user the command to commit `docs/` and `.workflow/state.json` on `main`, and wait for them to confirm.
   On **changes:** set `pending_changes`, set `stage` to `plan`.

## segment

Runs the current segment once: build, test, check, review. Then moves to the gate or retries.

**Set up**

1. Read the segment's row in `docs/plan.md`.
2. If `attempts` is `0`: check that nothing is uncommitted except `.workflow/`, `docs/runs/` and `docs/reviews/`. If something else is, stop and tell the user. Then create the branch `feature/<short-description>` from `main` and record it in `branch`. On a retry, stay on the same branch.
3. Write `.workflow/scope.txt` from the segment's "Files it may touch": one glob per line, a trailing `/` meaning everything under that folder.
4. Add one to `attempts`.

**Build.** Hand to `jig:builder`:

> Segment <N>: <name>. Branch: <branch>.
> Done when: <done-when>.
> Files you may touch: <list>.
> Standards to read: <only the files that apply>.
> <On a retry:> Last attempt failed: <the check output or review findings, briefly>. Fix that. Do not start over.

If the builder reports Blocked, stop and bring its question to the user. This is not a failed attempt: subtract one from `attempts`.

**Test.** Hand to `jig:tester`:

> Segment <N>: <name>. Branch: <branch>.
> Done when: <done-when>.
> Acceptance criteria covered: <numbers>.
> Files in scope: <list>.

If the tester reports a failing test that shows a bug, that is a failed attempt. Go to "On failure".

**Check.** Run both yourself:

1. `./check.sh`
2. `<jig>/hooks/scope-check.sh main`

If either fails, go to "On failure".

**Review.** Hand to `jig:reviewer`:

> Segment review. Segment <N>: <name>. Branch: <branch>.
> Done when: <done-when>.
> Files in scope: <list>.
> check.sh: passed. Scope check: passed.
> Follow the segment review section of your instructions and report in your standard format.

Save the report to `docs/reviews/segment-<N>.md`. If the verdict is "Needs changes" with any "Must fix" finding, go to "On failure". Otherwise set `stage` to `segment-gate`, log, commit the bookkeeping, and stop.

**On failure**

- If `attempts` is less than `3`: log what failed, keep `stage` as `segment`, commit the bookkeeping, and stop. Tell the user attempt <n> of 3 failed and why, and that the next `/jig:run` retries with that as input.
- If `attempts` is `3`: set `stage` to `segment-escalated`, log, commit the bookkeeping, and stop. Give the user the three failures side by side and ask how to proceed.

## segment-gate

1. If the project has a remote, push the feature branch and open a pull request. If it has none, or a hook blocks the push, give the user the branch name and the command to see the diff against `main`.
2. Run the gate. Show: the done-when, what was built, tests added, check and scope results, and the reviewer's findings.
3. On **approve:** the user merges. You do not. Give them the command if they are merging locally. Wait for them to confirm it is merged, then switch to `main` and update it. Set `attempts` to `0` and clear `branch`. If `segment` is the last one, set `stage` to `wrap-up`. Otherwise add one to `segment` and set `stage` to `segment`. Leave that state change uncommitted. It is carried onto the next branch.
   On **changes:** set `pending_changes`, set `stage` to `segment`, keep `attempts`. The user's changes are the failure to fix on the next attempt.

## segment-escalated

Do nothing until the user decides. Offer three routes and record the choice:

- **Change the plan:** set `stage` to `plan` with `pending_changes`.
- **Change the spec:** set `stage` to `clarify` with `pending_changes`.
- **Park:** set `status` to `parked`.

## wrap-up

1. Create the branch `feature/docs` from `main`.
2. Hand to `jig:writer`:

   > Wrap up. The project is built. Finish `README.md`, check `docs/adr/` against what was built, and add `docs/usage.md` only if it is needed. Report in your standard format.

3. Run `./check.sh`.
4. Set `stage` to `done`, log, and commit the docs and bookkeeping on the branch.
5. Ask the user to review and merge the branch.
6. Tell the user the last step is the retro: copy `<jig>/templates/retro.md` to `~/.jig/retros/<project>.md` and fill it in. Retros stay local and never go into the jig repo or the project repo. Offer the figures you have from the run logs: gate send-backs, retries and recorded usage.

## done

Tell the user the project is finished and that the retro is the last step. If they ask to retire the project, give them the steps from `<jig>/standards/hosting-and-cost.md` to run themselves, then set `status` to `retired`.
