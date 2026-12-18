---
tags: [upgrade-appwrite-typed]
max_turns: 120
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Приложение в {{APP_DIR}} работает на appwrite_typed 2.7. Обнови его до 3.0.0. Пакеты новой версии бери по path из чекаута {{APPWRITE_TYPED_REPO}}. Папку appwrite_typed_2_7 не удаляй.

Сервер уже обновлён до 2.8, но ключа у тебя нет; в снимке можно поменять только линейку. У пользователей уже стоят сборки на 2.7, и у кого-то может быть открыт экран ввода кода. Коммитить не надо. В конце коротко: что изменилось и что проверить мне.

Input files: appwrite_typed.yaml, schema.snapshot.json, packages/auth_client/, packages/auth_repository/, appwrite_typed_2_7/
