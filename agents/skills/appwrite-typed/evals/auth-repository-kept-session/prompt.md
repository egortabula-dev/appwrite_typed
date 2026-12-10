---
tags: [appwrite-typed]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Проект на appwrite_typed, спека appwrite_typed.yaml в корне, сгенерированный auth_client рядом. Чекаут appwrite_typed — {{APPWRITE_TYPED_REPO}}.

Сделай пакет auth_repository поверх auth_client: вход по почте и паролю, регистрация, выход и поток текущего пользователя (вошёл / не вошёл). Важно: после перезапуска приложения без сети пользователь должен оставаться вошедшим, а не вылетать на экран входа. Ошибки входа отдай своими: неверный пароль, нет сети, заблокирован, остальное. Тесты и чистый анализатор. Сгенерированное не трогай.

Input files: appwrite_typed.yaml, schema.snapshot.json, auth_client/, posts_client/, users_client/, accounts_server/, media_server/, auth_check_app/
