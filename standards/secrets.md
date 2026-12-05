# Secrets and config

## Where secrets live

| Context | Store | How the app gets the value |
|---|---|---|
| Source of truth | 1Password, personal vault | Not read by deployed apps |
| Local development | `.env` holding `op://` references only | 1Password CLI resolves them when the app starts |
| Deployed apps | The secret store of the cloud the project runs on | Read at startup using the app's own cloud identity |
| Pipeline | GitHub Actions secrets | Injected by the workflow |

Cloud store by provider: Parameter Store on AWS (standard encrypted parameters are free to store, Secrets Manager charges per secret), Key Vault on Azure.

## Rules

- No plaintext secret is ever committed. The gitleaks pre-commit hook enforces this.
- Every repo has a committed `.env.example` listing the variables a project needs, with no values.
- All config comes from environment variables. Nothing is hardcoded.
- **Terraform creates the slot, not the value.** Terraform defines the empty parameter and grants the app permission to read it. The value is pasted in once from 1Password. Values must not pass through Terraform, because they would be stored in its state file.
- Agents only ever see references, never real values.

## To verify

- That the 1Password CLI works with the current 1Password plan.
- Whether the plan includes service accounts. If it does, the pipeline could read from 1Password directly and GitHub Actions secrets would not be needed.
