---
type: llm
focus: trace
weight: 1
---

The route implementation in reports_function/lib/routes.dart reads the account through `caller` of the function clients (Option<CallerAccountClient>) and its get(), not through a hand-built Account or a raw header parse.
