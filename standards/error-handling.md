# Error handling

Principle: keep the project running, tell the user what happened, and let them decide what to do.

## Outbound calls

Every call that leaves the app (an external API, a bank feed, a hosted database) gets:

- A timeout.
- A retry policy for failures that are likely to be temporary.
- A circuit breaker, so a failing dependency is cut off instead of dragging the app down.

Libraries: Polly for .NET, opossum for Node.

Circuit breakers apply to outbound calls only. They are not a substitute for handling errors inside the app.

## Errors returned to the UI

- Every API error uses one structured shape: a stable code, a human-readable message, and what the user can do next.
- The UI turns that into a message with choices, such as retry, skip or edit the input.
- Unexpected errors are caught at the edge, logged, and returned in the same shape. The app does not crash.

## Logging and monitoring

- Every error is logged with enough context to trace it, and with no secrets or personal data.
- The plan states what is monitored and how you find out something is broken.
