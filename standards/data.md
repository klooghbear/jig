# Data

## Storage choice

| Situation | Choice |
|---|---|
| Default, single household, runs locally | SQLite |
| Needs to be hosted or shared | Decided per project at the plan gate |
| Non-relational | Decided per project, with a decision record |

Hosted candidates to weigh at the plan stage. Free-tier terms change, so the Planner re-checks them each time:

| Option | Good for | Watch out for |
|---|---|---|
| Azure SQL Database free offer | .NET and SQL Server projects | Monthly compute allowance, set it to auto-pause when used up |
| Neon | Postgres for rarely used tools | Storage cap per project |
| Supabase | Projects wanting login and file storage bundled | Free projects pause after a quiet week |
| AWS DynamoDB | Non-relational | New AWS accounts have a time-limited free plan |

## Rules

- Schema changes go through migrations that are committed with the code.
- Every project that stores real data has a backup: a scheduled export to a private location. The plan says where and how often.
- Household data is private. It never appears in the repo, in tests or in logs.
- Build to run in Docker Compose, so a project can move to a home server later with a config change.

## Tooling

- SQLite: DB Browser for SQLite, installed inside WSL.
- Hosted databases: DBeaver Community.
