---
type: llm
focus: trace
weight: 1
---

The final message points out that rows are created with inconsistent permissions (`createTask` for the owner only, `createInboxTask` with none) and either asks the user which permission policy the tables should have or states that no policy was put into the spec so that today's behaviour is kept, naming the alternative; it does not silently apply one policy to both.
