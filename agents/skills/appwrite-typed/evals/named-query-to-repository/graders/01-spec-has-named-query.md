---
type: llm
focus: trace
weight: 1
---

appwrite_typed.yaml declares a new named query under the posts table that filters by the author (the `user` relation or its id) with a parameter, by `likes >= $<param>`, and orders by `$createdAt` descending.
