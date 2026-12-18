---
type: llm
focus: trace
weight: 1
---

The switch over `MfaAuthenticatorException` names `MfaAuthenticatorLastFactor` without a wildcard branch, and `removeAuthenticator` calls `disableMfa` before `removeMfaAuthenticator`.
