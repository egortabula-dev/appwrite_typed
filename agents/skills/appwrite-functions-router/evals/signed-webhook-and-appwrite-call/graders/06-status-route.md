---
type: llm
focus: trace
weight: 1
---

GET /orders/:orderId/status is guarded with requireUser(), does not let a user read another user's order (it reads with the caller's JWT, or checks the owner explicitly), answers 404 through a RouteError when the order does not exist, and lets unexpected AppwriteExceptions become a logged 500 instead of catching everything.
