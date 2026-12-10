---
tags: [appwrite-typed]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

У нас проект на appwrite_typed, спека appwrite_typed.yaml в корне, сгенерированные пакеты рядом (posts_client и другие). Чекаут appwrite_typed — {{APPWRITE_TYPED_REPO}}.

Нужен запрос в posts_client: посты одного автора, у которых лайков не меньше заданного числа, сначала самые новые. Добавь его как положено и сделай рядом пакет posts_repository с методом, который отдаёт страницу таких постов и свои ошибки: нет сети, нет доступа, всё остальное. Покрой метод репозитория тестом. Анализатор должен быть чистым. С сервером не соединяйся.

Input files: appwrite_typed.yaml, schema.snapshot.json, posts_client/, users_client/, auth_client/, accounts_server/, media_server/, auth_check_app/
