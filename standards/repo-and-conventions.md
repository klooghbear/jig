# Repo and conventions

## Visibility

Private by default. Public is decided case by case.

## Fork-ready rule

Always, even when private:

- No personal data or secrets in code.
- All config through environment variables.
- A README that gets a stranger running.
- Seed data instead of real data.

Only when making a repo public:

- Add a licence.
- Run a full-history secret scan first. Old commits become visible too.

## Stack

Chosen per project at the plan stage. Two starting templates:

| Template | Use for |
|---|---|
| .NET | The default for backends |
| Express with TypeScript | When Node suits the project better |

Each template ships with linting, formatting, test setup and the pipeline. Follow the conventions of the chosen stack.

## Segment zero

Every project starts with the same segment: scaffold from a template, pipeline, pre-commit hooks, `.env.example`, README skeleton.

## Git

- Branch from `main` as `feature/short-description`.
- Small, logical commits with a one-line message.
- One pull request per segment.
- Pull request descriptions cover What and Why, weighted toward why.

## Code style

- Simplicity wins over DRY and OOP when they conflict.
- No ternaries. Use `if` statements or a named method.
- Minimal comments. Add one only when the code cannot be made clear on its own or an edge case needs context.
