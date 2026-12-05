# UI

## Framework

React or Vue, with TypeScript.

## State

In order of preference:

1. **Server data lives in a fetch-and-cache layer.** RTK Query for React.
2. **Component state stays local.**
3. **A global store is the exception** and needs a stated reason in the plan. Redux Toolkit for React, Pinia for Vue.

The aim is a UI that mostly reads, with as little shared state as possible.

## Accessibility

Automated only, as the baseline:

- A lint rule set that flags problems as code is written.
- An automated scan in the pipeline that fails the pull request on serious issues.

Before a project goes public, add a manual pass: a keyboard-only walkthrough and a screen reader check.

## Errors

The UI shows errors as messages with choices. See `error-handling.md`.
