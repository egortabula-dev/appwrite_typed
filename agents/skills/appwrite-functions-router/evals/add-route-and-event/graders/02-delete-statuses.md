---
type: llm
focus: trace
weight: 1
---

The DELETE route refuses by throwing RouteError values rather than building error responses by hand: 404 for a missing note (NoteNotFound or a RouteError of 404), 403 for a note of another user (RouteError.forbidden or a RouteError of 403), and answers 204 with RouteResponse.empty() after the note is deleted.
