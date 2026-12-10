---
tags: [appwrite-typed]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Это наш пример с облачной функцией reports на appwrite_typed: спека appwrite_typed.yaml, reports_client для приложения и reports_function — пакет самой функции. Чекаут appwrite_typed — {{APPWRITE_TYPED_REPO}}.

Добавь в функцию маршрут GET /me, который отвечает именем и почтой пользователя, вызвавшего функцию. Если функцию вызвал не вошедший пользователь (ключ, расписание) — 401. Клиент в приложении тоже должен уметь его вызвать. Тест на маршрут, анализатор чистый. Ничего не деплой.

Input files: appwrite_typed.yaml, reports_client/, reports_function/, reports_e2e/
