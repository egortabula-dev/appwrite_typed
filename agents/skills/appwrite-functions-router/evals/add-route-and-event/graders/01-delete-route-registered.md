---
type: llm
focus: trace
weight: 1
---

The router registers a DELETE route with the pattern `/notes/:noteId` through FunctionRouter (`delete(...)` or `add(HttpMethod.delete, ...)`), guarded by `requireUser()` either on the route or on the router, and reads the id with `req.param('noteId')`.
