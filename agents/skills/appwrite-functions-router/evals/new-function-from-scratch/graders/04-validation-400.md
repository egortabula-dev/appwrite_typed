---
type: llm
focus: trace
weight: 1
---

POST /orders reads the body with req.jsonMap (or req.json with a check) and refuses invalid input by throwing a RouteError with status 400 whose body or message names which fields are wrong; a body that is not JSON is also a 400.
