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
| `clarify`, `spec-gate` | `brief.md`, `spec.md`, `decision-map.md` |
| `plan`, `plan-gate` | `plan.md`, `decision-map.md`, `adr/` |
| everything else | nothing |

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
2. Read `<jig>/skills/grill/SKILL.md` and follow it in **spec mode**. If `pending_changes` is set, this is a return from the gate: grill only on what must change.
3. When `<records>/spec.md` is written, set `stage` to `spec-gate`, clear `pending_changes`, log, commit the bookkeeping, and stop.

## spec-gate

1. Hand to `jig:reviewer`:

   > Spec review. Inputs: `<records>/brief.md`, `<records>/spec.md`. Repo conventions: <the `conventions` paths under `<code>`, or "none">. Follow the spec review section of your instructions and report in your standard format.

2. Save the report to `<records>/reviews/spec.md`.
3. Run the gate. Lead with the reviewer's verdict and its "Must fix" findings.
4. On **approve:** set the spec's status line to `approved` and set `stage` to `plan`. Give the user the approval commit and wait for them to confirm. Then push and open the specs PR.
   On **changes:** set `pending_changes` to what must change, set `stage` to `clarify`.

## plan

1. Read `<jig>/skills/grill/SKILL.md` and follow it in **plan mode**. If `pending_changes` is set, grill only on what must change.
2. When `<records>/plan.md` is written, set `segments_total` from its segments table, set `stage` to `plan-gate`, clear `pending_changes`, log, commit the bookkeeping, and stop.

## plan-gate

1. Hand to `jig:reviewer`:

   > Plan review. Inputs: `<records>/spec.md`, `<records>/plan.md`, `<records>/adr/`. Mode: <mode>. Repo conventions: <paths or "none">. Follow the plan review section of your instructions and report in your standard format.

2. Save the report to `<records>/reviews/plan.md`.
3. Run the gate. Call out every paid resource and every allowed dependency by name, since approving the plan approves those.
4. On **approve:** set the plan's status line to `approved`, set `segment` to `0`, `attempts` to `0` and `stage` to `segment`. Give the user the approval commit and wait for them to confirm. Then push the specs branch.
   On **changes:** set `pending_changes`, set `stage` to `plan`.

## segment

Runs the current segment once: build, test, check, review. Then moves to the gate or retries.

**Baseline (segment 0 in `existing` mode).** There is nothing to build. On `main` in `<code>`, run the check (see `SKILL.md`).

- It passes: log the result, set `segment` to `1`, `attempts` to `0`, keep `stage` as `segment`, commit the bookkeeping, and stop.
- It fails: log it, commit the bookkeeping, and stop. Show the user the output. The repo has to pass its own check before Jig builds on it, so they either fix `main` outside Jig or change `check` in `project.json`. This is not a failed attempt.

**Set up**

1. Read the segment's row in `<records>/plan.md`.
2. If `attempts` is `0`: run `git -C <code> status --porcelain`. If it prints anything, stop and tell the user. Create the branch `feature/<short-description>` from `main` and record it in `branch`. With `merge: others`, branch from `main` even if earlier segments are unmerged. If the plan says this segment depends on an unmerged one, stop instead and tell the user it has to wait for that merge. On a retry, stay on the same branch.
3. Write `<work>/scope.txt` from the segment's "Files it may touch": one glob per line, relative to `<code>`, a trailing `/` meaning everything under that folder.
4. Add one to `attempts`.

**Build.** Hand to `jig:builder`:

> Segment <N>: <name>. Branch: <branch>. Code repo: `<code>`.
> Spec: `<records>/spec.md`. Plan: `<records>/plan.md`.
> Done when: <done-when>.
> Files you may touch: <list>.
> Check command: <the check>.
> Standards to read: <only the files that apply>. Repo conventions: <paths or "none">.
> <On a retry:> Last attempt failed: <the check output or review findings, briefly>. Fix that. Do not start over.

If the builder reports Blocked, stop and bring its question to the user. This is not a failed attempt: subtract one from `attempts`.

**Test.** Hand to `jig:tester`:

> Segment <N>: <name>. Branch: <branch>. Code repo: `<code>`.
> Spec: `<records>/spec.md`.
> Done when: <done-when>.
> Acceptance criteria covered: <numbers>.
> Files in scope: <list>.

If the tester reports a failing test that shows a bug, that is a failed attempt. Go to "On failure".

**Check.** Run both yourself, from `<code>`:

1. The check command.
2. `<jig>/hooks/scope-check.sh main`

If either fails, go to "On failure".

**Review.** Hand to `jig:reviewer`:

> Segment review. Segment <N>: <name>. Branch: <branch>. Code repo: `<code>`.
> Spec: `<records>/spec.md`. Plan: `<records>/plan.md`.
> Done when: <done-when>.
> Files in scope: <list>.
> Check: passed. Scope check: passed.
> Follow the segment review section of your instructions and report in your standard format.

Save the report to `<records>/reviews/segment-<N>.md`. If the verdict is "Needs changes" with any "Must fix" finding, go to "On failure". Otherwise set `stage` to `segment-gate`, log, commit the bookkeeping, and stop.

**On failure**

- If `attempts` is less than `3`: log what failed, keep `stage` as `segment`, commit the bookkeeping, and stop. Tell the user attempt <n> of 3 failed and why, and that the next `/jig:run` retries with that as input.
- If `attempts` is `3`: set `stage` to `segment-escalated`, log, commit the bookkeeping, and stop. Give the user the three failures side by side and ask how to proceed.

## segment-gate

1. With `merge: self`: if the code repo has a remote, push the feature branch and open a pull request. If it has none, or a hook blocks the push, give the user the branch name and the command to see the diff against `main`.
   With `merge: others`: do not push yet. The gate decides whether it goes out for review.
2. Run the gate. Show: the done-when, what was built, tests added, check and scope results, and the reviewer's findings.
3. On **approve:**
   - `merge: self`: the user merges. You do not. Give them the command if they are merging locally. Wait for them to confirm it is merged, then switch `<code>` to `main` and update it.
   - `merge: others`: push the feature branch and open its pull request for independent review. Do not wait for the merge. Switch `<code>` back to `main` and update it.
   - Then: set `attempts` to `0` and clear `branch`. If `segment` is the last one, set `stage` to `wrap-up`. Otherwise add one to `segment` and set `stage` to `segment`. Give the user the approval commit for the specs repo, wait for them to confirm, then push the specs branch.
   On **changes:** set `pending_changes`, set `stage` to `segment`, keep `attempts`. The user's changes are the failure to fix on the next attempt.

## segment-escalated

Do nothing until the user decides. Offer three routes and record the choice:

- **Change the plan:** set `stage` to `plan` with `pending_changes`.
- **Change the spec:** set `stage` to `clarify` with `pending_changes`.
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
