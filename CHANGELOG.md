# Changelog

One line per version: what changed, and which retro prompted it.

## v0.4 (in progress)

Deeper grilling and a five-member review panel. Grilling now runs two passes in each mode: decisions one at a time, then an adversarial sweep of numbered probe batches (permission boundaries, data states, failure modes, races, abuse; in plan mode also injection, SSRF, per-object authorisation, secrets, migrations). Specs gain actors and permissions, edge cases, abuse cases, negative criteria and "Open questions"; plans gain a threat model, failure handling, traceability and "Open contradictions". A contradiction anywhere halts the stage and rolls back to the grilling that preceded it. `jig:reviewer` is replaced by `jig:code-reviewer`, `jig:test-reviewer`, `jig:business-reviewer` (Sonnet 5.5) and `jig:security-reviewer` (Opus 5.5), run in parallel with the orchestrator as first member; business and security review the spec, all four review the plan and each segment. Security findings of Medium or above veto the gate. Asked for directly, ahead of a retro.

Builder and tester now have separate scopes. Plans list "Code it may touch" and "Tests it may touch" per segment, test globs in `scope.txt` start with `test:`, the scope lock keeps the builder off test files and the tester on them, and `scope-check.sh --role builder|tester <start>` checks what each changed since its handover. A builder that thinks a test is wrong stops and reports it instead of editing it. Prompted by comparing Jig with a deterministic-shell factory design, ahead of a retro.

## v0.3

Records moved out of the code repo into a specs repo: one folder per project at `jig/<slug>/`, on the branch `jig/<slug>` in a per-project worktree, with one pull request per project from the spec gate on. Local `~/.jig/config.json` names the specs repos and `~/.jig/projects.json` registers each code repo, replacing the in-repo state folder that every hook used to look for. New `project.json` settings (`mode`, `merge`, `check`, `conventions`) let Jig run on existing repos. Branch protection now covers specs repos and `git -C`, and the scope lock keeps subagents out of specs and, while a project is active, the main conversation out of code. Asked for directly, ahead of a retro, so Jig can be used on repos where its files must never appear.

## v0.2

Packaged as a Claude Code plugin: `/jig:run`, `/jig:grill`, agents `jig:<role>`, hooks registered by `hooks/hooks.json`, `install.sh` removed. Scope lock now refuses any unknown `jig:*` agent. Retros and run notes moved out of the repo to `~/.jig/retros/`; the template is now `templates/retro.md`. Added `secret-gate.sh`: gitleaks scans every commit, push and `gh pr create` that Claude runs, in every repo, and the hook refuses if it cannot scan. Asked for directly, ahead of a retro.

## v0.1

First draft. Workflow design, ten standards, two skills (`jig-run`, `jig-grill`), four subagents, three hooks and a scope check. Hooks tested with simulated input. Nothing yet run inside Claude Code.
