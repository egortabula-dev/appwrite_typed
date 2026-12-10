---
type: llm
focus: trace
weight: 1
---

A second delivery of the same payment.succeeded event is answered 2xx and leaves the data as after the first (the write is absolute, or the event id is recorded and a repeat detected), and a test sends the same event twice and asserts this.
