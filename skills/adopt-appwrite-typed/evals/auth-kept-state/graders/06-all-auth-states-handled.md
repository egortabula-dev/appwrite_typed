---
type: llm
focus: trace
weight: 1
---

The code that turns `AuthClient.state` into the status of the app handles `AuthUnknown`, `SignedOut`, `SignedIn` and `MfaRequired` explicitly, without a wildcard branch that would swallow one of them.
