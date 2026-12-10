---
type: llm
focus: trace
weight: 1
---

feed_repository first reads the posts of the author through the generated PostsClient and then subscribes to its generated watch method (watchPosts or a named stream), not to the raw Realtime SDK.
