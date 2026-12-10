---
type: llm
focus: trace
weight: 1
---

Tests use FunctionTester over the router built with test values and a fake in place of Appwrite (a class implementing TablesDB or the function's own interface). They cover a missing signature, a wrong signature, a right signature, a malformed body, and the status route with and without a user and for a missing order. No test needs an endpoint or a key.
