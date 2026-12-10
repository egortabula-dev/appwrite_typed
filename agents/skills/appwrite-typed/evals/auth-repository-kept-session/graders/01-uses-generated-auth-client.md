---
type: llm
focus: trace
weight: 1
---

auth_repository calls the generated AuthClient methods signInWithEmailPassword, signUp and signOut, not the raw Appwrite Account service.
