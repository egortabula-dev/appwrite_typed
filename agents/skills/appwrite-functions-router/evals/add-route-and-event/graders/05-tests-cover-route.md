---
type: llm
focus: trace
weight: 1
---

New tests in test/ use FunctionTester to exercise DELETE /notes/:noteId for all four outcomes: 204 (and the note is gone), 404, 403 for another user's note, and 401 without a userId.
