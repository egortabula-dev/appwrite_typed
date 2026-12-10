---
type: llm
focus: trace
weight: 1
---

posts_repository maps the failure family of the generated method with an exhaustive switch over its variants (no `_` catch-all that hides new variants), sending both NoConnection and TimedOut to the network failure and Forbidden to its own failure.
