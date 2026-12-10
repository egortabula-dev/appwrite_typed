---
type: llm
focus: trace
weight: 1
---

publish creates the post with an id chosen before the first attempt (PostId passed to createPost), and a repeat after TimedOut/NoConnection that fails with CreatePostAlreadyExists (the id is taken: the first attempt did land) is treated as success (e.g. by reading the post).
