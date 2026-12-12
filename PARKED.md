# Parked

Ideas deliberately left out for now, with the trigger for bringing each back.

| Item | Bring it back when |
|---|---|
| Light track for tiny projects | A small project shows the full flow is too heavy |
| Feature flagging | A project needs gradual release or a kill switch. Start with config-based flags |
| Hardware "human task" steps | The first hardware project starts, such as a Raspberry Pi weather station |
| Engaging user experience layer | The core flow has run on a real project. Partly covered by grilling |
| Standards for work | A work project needs rules beyond what its own `conventions` files and `mode: existing` cover. The standards are written for personal projects |
| Home server | Hardware is bought. Projects already run in Docker Compose to make the move easy |
| Specs site | Two Jig projects exist in one specs repo. A private docs site over the specs repo's `jig/` folders, to read them in one place. The specs repo stays the source of truth |
| Hosted secrets manager | Rotating or sharing secrets across projects becomes a chore |

## Done

| Item | Done in |
|---|---|
| Work use: running Jig on repos you do not own | v0.3. Records moved to a specs repo, so nothing of Jig's enters the code repo. `project.json` adds `mode: existing` (baseline instead of scaffold), `merge: others`, `check` and `conventions`. Still open: "Standards for work" above |

## Open items to verify

- 1Password CLI and service accounts on the current plan. See `standards/secrets.md`.
- GitHub Actions allowance for private repos. See `standards/ci-cd.md`.
