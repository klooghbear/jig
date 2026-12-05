# Security

## Baseline for every project

| Concern | Tool | Where it runs |
|---|---|---|
| Vulnerable dependencies | Dependabot | GitHub, on every repo |
| Code issues | Semgrep (open source) | GitHub Actions, on every pull request |
| Committed secrets | gitleaks | Pre-commit hook and GitHub Actions |

Repos are private by default. GitHub's built-in code scanning and secret scanning are free on public repos only, which is why the pipeline runs open-source equivalents.

If a repo goes public, also turn on GitHub's CodeQL and secret scanning.

## Rules

- Validate all input at the boundary of the system.
- Authentication and authorisation are decided at the plan stage and recorded as a decision record.
- **Least privilege between systems.** Every token, key or role that lets one system call another gets only the access it needs. The plan lists each one and its scope.
- No real personal data in code, tests, fixtures or examples. Use seed data.

## Checked at review

- All three scanners pass.
- Every system-to-system credential in the plan has a stated scope.
- No secrets or personal data in the diff.
