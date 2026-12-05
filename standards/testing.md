# Testing

## Coverage

- Target 100% coverage, including branches, on new and changed code.
- Every test must check behaviour that matters. No trivial tests and no contrived edge cases written only to raise coverage.
- If a line can only be covered that way, flag it. Do not write the test.
- Cover each behaviour once.

## Where behaviour is tested

| Project shape | Approach |
|---|---|
| Services with component or integration tests | Cover behaviour there first. Unit tests only for edge cases those tests cannot reach |
| Monoliths | Unit tests in isolation carry most of the coverage |

End-to-end tests cover the few journeys that matter most to the user. The plan names them.

## Rules

- The spec's acceptance criteria are the source for tests. Each criterion maps to at least one test.
- In test code, the only comments are `// Arrange`, `// Act`, `// Assert`.
- No agent may claim tests pass without having run them.
- Test frameworks follow the stack: xUnit or NUnit for .NET, Jest and React Testing Library for TypeScript.
