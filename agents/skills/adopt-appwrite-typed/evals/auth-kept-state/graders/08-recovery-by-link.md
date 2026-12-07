---
type: llm
focus: trace
weight: 1
---

Password recovery uses the link flow of the generated client: `sendRecoveryLink` with the existing return address `https://cabinet.example.com/recovery`, and `confirmRecovery` with a `RecoveryCallback` obtained from `AuthCallback.parse` of the incoming link.
