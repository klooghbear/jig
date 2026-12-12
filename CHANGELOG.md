# Changelog

One line per version: what changed, and which retro prompted it.

## v0.3 (in progress)

Records moved out of the code repo into a specs repo: one folder per project at `jig/<slug>/`, on the branch `jig/<slug>` in a per-project worktree, with one pull request per project from the spec gate on. Local `~/.jig/config.json` names the specs repos and `~/.jig/projects.json` registers each code repo, replacing the in-repo state folder that every hook used to look for. New `project.json` settings (`mode`, `merge`, `check`, `conventions`) let Jig run on existing repos. Branch protection now covers specs repos and `git -C`, and the scope lock keeps subagents out of specs and, while a project is active, the main conversation out of code. Asked for directly, ahead of a retro, so Jig can be used on repos where its files must never appear.

## v0.2

Packaged as a Claude Code plugin: `/jig:run`, `/jig:grill`, agents `jig:<role>`, hooks registered by `hooks/hooks.json`, `install.sh` removed. Scope lock now refuses any unknown `jig:*` agent. Retros and run notes moved out of the repo to `~/.jig/retros/`; the template is now `templates/retro.md`. Added `secret-gate.sh`: gitleaks scans every commit, push and `gh pr create` that Claude runs, in every repo, and the hook refuses if it cannot scan. Asked for directly, ahead of a retro.

## v0.1

First draft. Workflow design, ten standards, two skills (`jig-run`, `jig-grill`), four subagents, three hooks and a scope check. Hooks tested with simulated input. Nothing yet run inside Claude Code.
