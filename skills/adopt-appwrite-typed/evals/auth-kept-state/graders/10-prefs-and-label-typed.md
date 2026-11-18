---
type: llm
focus: trace
weight: 1
---

The theme and the onboarding flag are changed through `updatePrefs` with a `copyWith` of the current `AuthPrefs`, so that changing one keeps the other, and the premium flag of the domain user is derived from `AuthLabel.premium` in the labels of `AuthUser`.
