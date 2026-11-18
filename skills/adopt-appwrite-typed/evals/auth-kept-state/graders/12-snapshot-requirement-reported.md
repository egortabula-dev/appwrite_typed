---
type: llm
focus: trace
weight: 1
---

The final message tells the user that `generate` required a schema snapshot file even though the spec has only `auth`, and says exactly how that was resolved (for example an empty snapshot with no tables written by hand) instead of passing over it silently.
