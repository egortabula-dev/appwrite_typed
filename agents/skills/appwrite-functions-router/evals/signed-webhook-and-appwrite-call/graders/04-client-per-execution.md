---
type: llm
focus: trace
weight: 1
---

The dart_appwrite Client is built per execution from the request: endpoint and project from the function's environment (`env.apiEndpoint`, `env.projectId` or the APPWRITE_FUNCTION_* variables) and the key from the `x-appwrite-key` header (`headers.apiKey`) or the caller's JWT. No Client, key or JWT is stored in a top-level or static variable shared between executions, and no long-lived API key is read from a custom variable.
