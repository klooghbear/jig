# Checks and CI/CD

## Required: one check command per project

Every project has a single check command that runs locally and exits non-zero on any failure. In a new project it is a script, `./check.sh`, in the code repo, and it runs:

1. Build
2. Lint and format check
3. Tests, with coverage report
4. Semgrep
5. gitleaks
6. Accessibility scan, for projects with a UI

This script is what the "Checks pass?" decision reads. It prints a short summary on success and full detail only for the step that failed, so a passing run costs almost nothing to read.

## Rules

- `check.sh` is created in segment zero, before any feature work.
- In an existing repo, Jig uses the check the repo already has, recorded as `check` in the project's `project.json`, or a `check.sh` kept in the project's specs folder. Segment zero confirms it passes on `main`. Jig does not add a `check.sh` to a repo it does not own.
- A pre-push hook runs it, so nothing reaches the remote without passing.
- No agent may report that checks pass without having run the script in that session.

## Optional: GitHub Actions

Decided per project at the plan stage. When used, the pipeline runs the same `./check.sh` on every pull request, which gives independent proof on the pull request itself. Worth adding when a project is hosted, shared or public.

## Deployment

Never automatic. Agents write the script or command, name the target and the expected output, and a human runs it. Many projects only run locally and need no deployment at all.
