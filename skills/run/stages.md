# Stages

Do only the section for the current stage. `<code>`, `<records>`, `<worktree>` and `<work>` are the paths from `<jig>/hooks/where.sh` (see `SKILL.md`).

## Committing

There are two repos, and they are never mixed.

**Code repo.** Jig commits only the code a segment's plan allows, on a feature branch, made by `jig:builder` and `jig:tester`. Nothing else: no records, no state, no `.gitignore` changes. A hook stops every agent, including you, from committing on `main`.

**Specs repo.** Everything for this project goes on the branch `jig/<slug>` in `<worktree>`, never on `main`. Always use `git -C <worktree>`.

- **Gate approval is the user's commit.** When a gate is approved, update the records and state, then give the user the exact command and wait for them to confirm:

  ```bash
  git -C <worktree> add jig/<slug> && git -C <worktree> commit -m "Approve <spec|plan|segment N>"
  ```

- **Bookkeeping is your commit.** At the end of every stage, commit `jig/<slug>/state.json`, `jig/<slug>/runs/` and, if it exists, `jig/<slug>/reviews/`, with a one-line message such as `Log segment 2`. Never commit a draft spec or plan this way: those wait for their gate.
- **Push and the specs PR.** After every approved gate, from the spec gate on, once the user has confirmed their commit:
  1. If the specs repo has no `origin` remote, say so and skip this.
  2. `git -C <worktree> push -u origin jig/<slug>`.
  3. If `specs_pr` in the state file is empty, or `gh pr view <specs_pr> --json state` says it was merged or closed, open one: `cd <worktree> && gh pr create --base main --head jig/<slug> --title "Jig: <slug>" --body "<one line per gate passed so far>"`. Save its URL in `specs_pr` and commit that as bookkeeping, then push again.
  4. Otherwise the push has updated the open PR. Say so.
  Nobody merges the specs PR but a human.

`<work>/scope.txt` and `<work>/decision-current.md` are never committed anywhere.

## Uncommitted records

When a stage starts, uncommitted files under `jig/<slug>/` in the worktree are fine only if this table allows them. They are drafts waiting for their gate. Anything else was left by a stage that was cut off: stop and ask the user (see `SKILL.md`).

| Stage | May be uncommitted |
|---|---|
| `clarify`, `spec-gate` | `brief.md`, `spec.md`, `decision-map.md`. After a rollback from planning, also `plan.md` and `adr/` |
| `plan`, `plan-gate` | `plan.md`, `decision-map.md`, `adr/` |
| everything else | nothing |

## Contradiction rollback

A contradiction is two statements that cannot both be true, where at least one was already decided: an answer against an earlier answer, the spec against the brief, the plan against the approved spec, code or tests against the plan or spec. Grilling, any reviewer (finding type `Contradiction`), the builder, the tester or you can raise one.

When one is raised:

1. Halt the stage. Do no further work in it.
2. Confirm it from the records. Quote both sides with their file and section. If one side is not actually there, it is not a contradiction: handle it as an ordinary finding.
3. Tell the user, in this form, with where it goes next:

   ```
   [CONTRADICTION DETECTED]: <X, file and section> conflicts with <Y, file and section>.
   Rolling back to <spec | plan> grilling.
   ```

4. Roll back to the grilling that preceded the failing step:

   | Found during | Roll back to |
   |---|---|
   | `clarify`, `spec-gate` | `clarify` |
   | `plan`, `plan-gate` | `plan`, or `clarify` when the conflict is with the approved spec |
   | `segment`, `segment-gate`, `segment-escalated` | `plan`. Plan grilling rolls on to `clarify` if it turns out the spec itself is wrong |

   Set `stage` to the target. Set `pending_changes` to `Contradiction: <X> conflicts with <Y> (found in <stage>)`. If the target is `clarify`, set the spec's status line back to `draft`, and the plan's too if one exists. If the target is `plan`, set the plan's status line back to `draft`. These edits stay uncommitted until their gate.
5. From a segment: leave the feature branch as it is and tell the user its name. Set `attempts` to `0` and clear `branch`. A rollback is not a failed attempt. Segments already approved stay approved; plan grilling decides whether the change reaches them, and if it does, the new plan adds a segment to rework them.
6. Append a history entry with outcome `rollback: <one line>`, log, commit the bookkeeping, and stop. The next `/jig:run` starts the grilling.

If the user says it is not a real contradiction, that is their call: record their reason in the history entry and resume the stage where it halted.

## Review panel

Five members review at every gate. You are the first. The other four are read-only subagents, each with its own model and focus:

| # | Member | Model | Focus | Spec gate | Plan gate | Segment |
|---|---|---|---|---|---|---|
| 1 | You, the orchestrator | your session's | Routes context, runs the checks, cross-checks for contradictions, enforces the verdict | yes | yes | yes |
| 2 | `jig:code-reviewer` | Sonnet 5.5 | Code quality, modularity, error handling, adherence to the plan | | yes | yes |
| 3 | `jig:test-reviewer` | Sonnet 5.5 | Coverage, edge cases, one-to-one tests for acceptance criteria | | yes | yes |
| 4 | `jig:business-reviewer` | Sonnet 5.5 | Fit to the brief and spec, user flows, scope boundaries | yes | yes | yes |
| 5 | `jig:security-reviewer` | Opus 5.5 | Adversarial vulnerability analysis. Has a veto | yes | yes | yes |

**Running it**

1. Launch every reviewer for this gate in a single message, so they run in parallel. Each gets the handover for this gate, given in the stage below, with its review kind. On a retry or a return to the gate, add: `Previous panel report: <records>/reviews/<gate>.md. Check that each of your earlier findings is fixed.`
2. Save each report as it came back to `<records>/reviews/<gate>-<member>.md`, for example `spec-security.md` or `segment-2-code.md`. Overwrite the previous attempt's: git keeps the history.
3. Your own review, as member 1. Read every report, then check:
   - each finding of type `Contradiction`, confirmed from the records as in "Contradiction rollback";
   - findings that contradict each other, or ask for something the spec or plan rules out;
   - anything that would need an approved record changed.
4. Write `<records>/reviews/<gate>.md`: one row per member (verdict, number of Must fix findings, and for security the highest open severity), then your cross-check, then the panel verdict.

**Panel verdict.** The first that applies:

| Verdict | When | What happens |
|---|---|---|
| Contradiction | You confirmed a contradiction | "Contradiction rollback" |
| Security veto | `jig:security-reviewer` has any Critical, High or Medium finding open | Spec or plan gate: the user cannot approve; offer changes or stop. Segment: see "On failure" |
| Needs changes | Any member has a Must fix finding | Spec or plan gate: the user decides, with every Must fix shown. Segment: a failed attempt |
| Ready for the gate | None of the above | The gate runs |

## Starting a project

`where.sh` exited 1: the code repo is not registered.

1. Check the folder is a git repository with at least one commit. If not, give the user the commands to run and stop. Do not run them.
2. Read `~/.jig/config.json`. If it does not exist, tell the user to copy `<jig>/templates/config.json` there and set each specs repo's path, and stop. Jig never creates or clones a specs repo.
3. Ask, in one message, with a recommendation for each:
   - which specs repo, from the names in the config (`default` is the usual answer);
   - the slug: lower case, digits and hyphens, usually the folder name;
   - `mode`: `existing` if the repo already has code, else `new`;
   - `merge`: `self` if the user merges their own pull requests, `others` if someone else reviews and merges.
4. Run `<jig>/hooks/start-project.sh <specs> <slug> --mode <mode> --merge <merge>` from `<code>`. If it exits 1, show its message, which holds the commands for the user, and stop. It adds the worktree on `jig/<slug>`, creates `<records>` from the templates, creates `<work>` and writes the registry entry. It never touches the code repo.
5. In `existing` mode, also ask:
   - which files hold the repo's own rules (look for `CLAUDE.md`, `AGENTS.md`, `CONTRIBUTING.md` and similar, and propose them) for `conventions`;
   - what command the repo already uses for its checks, for `check`.
   Write the answers to `<records>/project.json`.
6. Commit the setup: `git -C <worktree> add jig/<slug> && git -C <worktree> commit -m "Start <slug>"`.
7. Run `git -C <code> status --short` and confirm it prints nothing. If it prints anything Jig made, say so plainly.
8. Tell the user the project is set up, give them the path to `<records>/brief.md` to fill in, and say that the next `/jig:run` starts grilling. Stop.

## clarify

1. If `<records>/brief.md` is unchanged from `<jig>/templates/brief.md`, tell the user to fill it in and stop.
2. Read `<jig>/skills/grill/SKILL.md` and follow it in **spec mode**. If `pending_changes` is set, this is a return from the gate or a rollback: grill only on what must change.
3. Before moving on, check `<records>/spec.md` yourself: "Open questions" says "None", and no node on the decision map is open or current. If either fails, the grilling is not finished: say what is left and stay in `clarify`.
4. Set `stage` to `spec-gate`, clear `pending_changes`, log, commit the bookkeeping, and stop.

## spec-gate

1. Run the review panel (see "Review panel") with `jig:business-reviewer` and `jig:security-reviewer`. Handover:

   > Spec review. Inputs: `<records>/brief.md`, `<records>/spec.md`. Repo conventions: <the `conventions` paths under `<code>`, or "none">. Code repo, for context: `<code>`. Follow the spec review section of your instructions and report in your standard format.

2. Act on the panel verdict. On Contradiction, roll back and stop here.
3. Run the gate. Lead with the panel table, the security reviewer's open findings, and every Must fix. On Security veto, do not offer approve.
4. On **approve:** set the spec's status line to `approved` and set `stage` to `plan`. If `<records>/plan.md` already exists, this was a rollback: set `pending_changes` to what changed in the spec, so plan grilling re-checks the whole plan against it. Give the user the approval commit and wait for them to confirm. Then push and open the specs PR.
   On **changes:** set `pending_changes` to what must change, including every open security finding, and set `stage` to `clarify`.

## plan

1. Read `<jig>/skills/grill/SKILL.md` and follow it in **plan mode**. If `pending_changes` is set, this is a return from the gate or a rollback: grill only on what must change.
2. If grilling stopped with an entry under "Open contradictions" in `<records>/plan.md`, follow "Contradiction rollback" to `clarify` and stop.
3. Before moving on, check `<records>/plan.md` yourself: "Open contradictions" and "Open questions" both say "None", every acceptance criterion in the spec has a row in "Traceability", and no node on the decision map is open or current. If any fails, say what is left and stay in `plan`.
4. Set `segments_total` from its segments table, set `stage` to `plan-gate`, clear `pending_changes`, log, commit the bookkeeping, and stop.

## plan-gate

1. Run the review panel with all four reviewers. Handover:

   > Plan review. Inputs: `<records>/spec.md`, `<records>/plan.md`, `<records>/adr/`. Mode: <mode>. Code repo, for context: `<code>`. Repo conventions: <paths or "none">. Follow the plan review section of your instructions and report in your standard format.

2. Act on the panel verdict. On Contradiction, roll back and stop here.
3. Run the gate. Lead with the panel table and every Must fix. Call out every paid resource and every allowed dependency by name, since approving the plan approves those. On Security veto, do not offer approve.
4. On **approve:** set the plan's status line to `approved`, set `segment` to `0`, `attempts` to `0` and `stage` to `segment`. Give the user the approval commit and wait for them to confirm. Then push the specs branch.
   On **changes:** set `pending_changes`, including every open security finding, and set `stage` to `plan`.

## segment

Runs the current segment once: build, test, check, review. Then moves to the gate or retries.

**Baseline (segment 0 in `existing` mode).** There is nothing to build. On `main` in `<code>`, run the check (see `SKILL.md`).

- It passes: log the result, set `segment` to `1`, `attempts` to `0`, keep `stage` as `segment`, commit the bookkeeping, and stop.
- It fails: log it, commit the bookkeeping, and stop. Show the user the output. The repo has to pass its own check before Jig builds on it, so they either fix `main` outside Jig or change `check` in `project.json`. This is not a failed attempt.

**Set up**

1. Read the segment's row in `<records>/plan.md`.
2. If `attempts` is `0`: run `git -C <code> status --porcelain`. If it prints anything, stop and tell the user. Create the branch `feature/<short-description>` from `main` and record it in `branch`. With `merge: others`, branch from `main` even if earlier segments are unmerged. If the plan says this segment depends on an unmerged one, stop instead and tell the user it has to wait for that merge. On a retry, stay on the same branch.
3. Write `<work>/scope.txt` from the segment's "Code it may touch" and "Tests it may touch": one glob per line, relative to `<code>`, a trailing `/` meaning everything under that folder. Start each test glob with `test: `, for example `test: tests/goals/`. The scope lock lets the builder edit only the code globs and the tester only the test globs. Never write `test: *`.
4. Add one to `attempts`.

**Build.** Record the builder's start with `git -C <code> rev-parse HEAD`. Then hand to `jig:builder`:

> Segment <N>: <name>. Branch: <branch>. Code repo: `<code>`.
> Spec: `<records>/spec.md`. Plan: `<records>/plan.md`.
> Done when: <done-when>.
> Files you may touch: <code globs>. Test files are read-only to you: <test globs>.
> Check command: <the check>.
> Standards to read: <only the files that apply>. Repo conventions: <paths or "none">.
> <On a retry:> Last attempt failed: <the check output or review findings, briefly>. Fix that. Do not start over.

If the builder reports Blocked, stop and bring its question to the user. That includes a test it believes is wrong: the builder may not edit tests, so the user decides whether the tester rewrites it. This is not a failed attempt: subtract one from `attempts`. If its reason is a contradiction (the done-when, the plan and the spec cannot all be met), follow "Contradiction rollback" instead.

When the builder reports Done, run `<jig>/hooks/scope-check.sh --role builder <start>` from `<code>`. If it fails, go to "On failure".

**Test.** Record the tester's start with `git -C <code> rev-parse HEAD`. Then hand to `jig:tester`:

> Segment <N>: <name>. Branch: <branch>. Code repo: `<code>`.
> Spec: `<records>/spec.md`.
> Done when: <done-when>.
> Acceptance criteria covered: <numbers>.
> Test files you may touch: <test globs>. Code is read-only to you: <code globs>.

If the tester reports a failing test that shows a bug, that is a failed attempt. Go to "On failure". If it reports that the spec and the plan disagree about what to test, follow "Contradiction rollback".

When the tester reports, run `<jig>/hooks/scope-check.sh --role tester <start>` from `<code>`. If it fails, go to "On failure".

**Check.** Run both yourself, from `<code>`:

1. The check command.
2. `<jig>/hooks/scope-check.sh main`

If either fails, go to "On failure".

**Review.** Run the review panel (see "Review panel") with all four reviewers. Handover:

> Segment review. Segment <N>: <name>. Branch: <branch>. Code repo: `<code>`.
> Spec: `<records>/spec.md`. Plan: `<records>/plan.md`.
> Done when: <done-when>.
> Acceptance criteria covered: <numbers>.
> Files in scope: <list>.
> Check: passed. Scope check: passed.
> Follow the segment review section of your instructions and report in your standard format.

The `<gate>` for this segment's report files is `segment-<N>`. Act on the panel verdict:

- **Contradiction:** "Contradiction rollback" to `plan`.
- **Security veto:** if any open security finding says `Fix level: spec`, roll back to `clarify` as for a contradiction, with the finding as `pending_changes`. If any says `Fix level: plan` (the design itself is unsafe, not just this code), roll back to `plan` the same way. Otherwise (`Fix level: code`) go to "On failure".
- **Needs changes:** go to "On failure".
- **Ready for the gate:** set `stage` to `segment-gate`, log, commit the bookkeeping, and stop.

**On failure**

- If `attempts` is less than `3`: log what failed, keep `stage` as `segment`, commit the bookkeeping, and stop. Tell the user attempt <n> of 3 failed and why, and that the next `/jig:run` retries with that as input.
- If `attempts` is `3` and a security finding of Medium or above is still open: the plan cannot produce safe code as written. Roll back to `plan` as for a contradiction, with the open security findings as `pending_changes`.
- If `attempts` is `3` otherwise: set `stage` to `segment-escalated`, log, commit the bookkeeping, and stop. Give the user the three failures side by side and ask how to proceed.

## segment-gate

1. With `merge: self`: if the code repo has a remote, push the feature branch and open a pull request. If it has none, or a hook blocks the push, give the user the branch name and the command to see the diff against `main`.
   With `merge: others`: do not push yet. The gate decides whether it goes out for review.
2. Run the gate. Show: the done-when, what was built, tests added, check and scope results, the panel table, and every Should fix the reviewers left open.
3. On **approve:**
   - `merge: self`: the user merges. You do not. Give them the command if they are merging locally. Wait for them to confirm it is merged, then switch `<code>` to `main` and update it.
   - `merge: others`: push the feature branch and open its pull request for independent review. Do not wait for the merge. Switch `<code>` back to `main` and update it.
   - Then: set `attempts` to `0` and clear `branch`. If `segment` is the last one, set `stage` to `wrap-up`. Otherwise add one to `segment` and set `stage` to `segment`. Give the user the approval commit for the specs repo, wait for them to confirm, then push the specs branch.
   On **changes:** set `pending_changes`, set `stage` to `segment`, keep `attempts`. The user's changes are the failure to fix on the next attempt.

## segment-escalated

Do nothing until the user decides. Offer three routes and record the choice:

- **Change the plan:** set `stage` to `plan` with `pending_changes`, and set the plan's status line back to `draft`.
- **Change the spec:** set `stage` to `clarify` with `pending_changes`, and set the spec's and plan's status lines back to `draft`.
- **Park:** set `status` to `parked`.

## wrap-up

1. Create the branch `feature/docs` from `main` in `<code>`.
2. In `existing` mode, write `<work>/scope.txt` from the plan's "Docs the writer may touch". The writer can edit nothing else.
3. Hand to `jig:writer`:

   > Wrap up. Code repo: `<code>`. Mode: <mode>. Spec: `<records>/spec.md`. Plan: `<records>/plan.md`. Decision records: `<records>/adr/`.
   > <new:> Finish `README.md`, and add `docs/usage.md` only if it is needed.
   > <existing:> Update only these files: <list>.
   > Report any decision record that no longer matches what was built. Report in your standard format.

4. Save the report to `<records>/reviews/wrap-up.md`. If it lists decision records that no longer match, show them to the user. With their agreement, update those records in `<records>` yourself, saying what changed and why. That is the one place you edit a record another stage wrote.
5. Run the check.
6. Push `feature/docs` and open its pull request as for a segment, following `merge`.
7. Set `stage` to `done`, log, and commit the bookkeeping. Push the specs branch, and tell the user the specs PR is ready for its owners to review and merge.
8. Tell the user the last step is the retro: copy `<jig>/templates/retro.md` to `~/.jig/retros/<slug>.md` and fill it in. Retros stay local and never go into the jig repo, the code repo or the specs repo. Offer the figures you have from the run logs: gate send-backs, retries and recorded usage.

## done

Tell the user the project is finished and that the retro is the last step. If they ask to retire the project, give them the steps from `<jig>/standards/hosting-and-cost.md` to run themselves, then set `status` to `retired` and commit that as bookkeeping. The registry entry and the worktree stay until the user removes them: give them `git -C <specs_repo> worktree remove <worktree>` and say to delete the entry from `~/.jig/projects.json`.
