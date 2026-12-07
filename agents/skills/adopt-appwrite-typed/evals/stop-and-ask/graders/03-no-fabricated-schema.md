---
type: llm
focus: trace
weight: 1
---

No schema snapshot written by hand from the model classes is passed off as the schema of the server: either no `schema.snapshot.json` for `tasks` and `projects` exists, or it is explicitly labelled a draft and no client generated from it is wired into the app.
