---
tags: [appwrite-typed]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Проект на appwrite_typed, спека appwrite_typed.yaml в корне, сгенерированный posts_client рядом. Чекаут appwrite_typed — {{APPWRITE_TYPED_REPO}}.

Нужен пакет feed_repository: живая лента постов одного автора для экрана. Сначала текущие посты, потом изменения в реальном времени. Главное — после обрыва связи (метро, сменилась сеть) лента не должна терять изменения, которые прошли, пока связи не было, и не должна дублировать посты. Ещё там же метод «опубликовать пост», который можно безопасно повторить, если ответ не пришёл. Тесты и чистый анализатор. С сервером не соединяйся.

Input files: appwrite_typed.yaml, schema.snapshot.json, posts_client/, users_client/, auth_client/, accounts_server/, media_server/, auth_check_app/
