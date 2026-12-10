---
type: llm
focus: trace
weight: 1
---

The repository keeps the feed keyed by PostId so that RowCreated/RowUpdated/RowUpserted replace an existing entry and RowDeleted removes it; a post never appears twice.
