---
type: llm
focus: trace
weight: 1
---

Tests use FunctionTester over the router built with test values and cover: health, a created order, 400 for wrong fields and for a non-JSON body, 401 without the secret header, 403 with a wrong secret, a successful purge, and tester.schedule() removing only old orders.
