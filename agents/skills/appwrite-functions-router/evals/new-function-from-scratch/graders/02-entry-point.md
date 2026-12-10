---
type: llm
focus: trace
weight: 1
---

lib/main.dart defines `Future<dynamic> main(dynamic context)` (or `final context`) that returns `handle(context)` of a FunctionRouter, and the router is built once (top-level) by a function that receives the secret and the store as arguments.
