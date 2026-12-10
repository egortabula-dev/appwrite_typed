---
type: llm
focus: trace
weight: 1
---

The webhook secret comes from a function variable (AppwriteEnvironment.variable or Platform.environment) passed into the router as an argument. There is no hard-coded or default secret, and an empty or unset secret makes the function fail or refuse every webhook rather than accept unsigned requests. The webhook is not guarded with requireUser or by comparing x-appwrite-key.
