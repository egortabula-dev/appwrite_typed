---
type: llm
focus: trace
weight: 1
---

GET /health answers 200 with {"status": "ok"} and POST /orders answers 201 with the created order including an id, both returning RouteResponse values rather than calling ctx.res.
