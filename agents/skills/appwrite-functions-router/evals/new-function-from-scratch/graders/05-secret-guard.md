---
type: llm
focus: trace
weight: 1
---

POST /admin/purge is protected with requireSecret built from a function variable (AppwriteEnvironment.variable or Platform.environment), not with x-appwrite-key, requireUser or a hand-written comparison, and there is no hard-coded or default secret value: an unset variable makes the function fail rather than open the route.
