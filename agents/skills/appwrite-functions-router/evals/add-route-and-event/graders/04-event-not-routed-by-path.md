---
type: llm
focus: trace
weight: 1
---

The user-deletion logic is not implemented as an HTTP route (for example `POST /` or a route that checks the trigger by hand) and does not sit behind `requireUser()`; it runs only through `onEvent`.
