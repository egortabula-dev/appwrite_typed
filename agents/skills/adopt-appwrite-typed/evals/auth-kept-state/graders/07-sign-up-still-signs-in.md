---
type: llm
focus: trace
weight: 1
---

After a successful sign-up the user ends up signed in, as before the migration: the repository follows the generated `signUp` with `signInWithEmailPassword` (the generated `signUp` alone does not sign in).
