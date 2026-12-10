---
type: llm
focus: trace
weight: 1
---

A test sends the user-deletion event with `FunctionTester.event('users.<id>.delete', payload: {...})` (a concrete event name, not the pattern) and checks that the deleted user's notes are removed while another user's notes remain.
