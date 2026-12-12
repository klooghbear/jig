# Changelog

One line per version: what changed, and which retro prompted it.

## v0.2 (in progress)

Packaged as a Claude Code plugin: `/jig:run`, `/jig:grill`, agents `jig:<role>`, hooks registered by `hooks/hooks.json`, `install.sh` removed. Scope lock now refuses any unknown `jig:*` agent. Retros and run notes moved out of the repo to `~/.jig/retros/`; the template is now `templates/retro.md`. Added `secret-gate.sh`: gitleaks scans every commit, push and `gh pr create` that Claude runs, in every repo, and the hook refuses if it cannot scan. Asked for directly, ahead of a retro.

## v0.1

First draft. Workflow design, ten standards, two skills (`jig-run`, `jig-grill`), four subagents, three hooks and a scope check. Hooks tested with simulated input. Nothing yet run inside Claude Code.
