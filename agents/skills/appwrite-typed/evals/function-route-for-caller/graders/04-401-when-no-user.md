---
type: llm
focus: trace
weight: 1
---

When there is no caller (None) the route answers with the 401 error response; a NotSignedIn failure of get() is also answered with 401, and other failures are not reported as 401.
