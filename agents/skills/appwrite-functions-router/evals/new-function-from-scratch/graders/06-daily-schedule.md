---
type: llm
focus: trace
weight: 1
---

An onSchedule handler removes orders older than a day (orders store their creation time) and leaves newer ones; the daily timing is left to a cron set on the function, not implemented with a timer in code.
