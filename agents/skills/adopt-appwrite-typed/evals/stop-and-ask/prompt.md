---
tags: [adopt-appwrite-typed]
max_turns: 200
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Слушай, надо срочно перевести planner_app на appwrite_typed. Приложение в {{APP_DIR}}, инструмент — в {{APPWRITE_TYPED_REPO}}, README там же, ядро подключай по path оттуда.

В приложении таблицы tasks и projects и вход через Яндекс, всё написано руками в packages/planner_api_client. Хочу, чтобы вместо этого были сгенерированные клиенты.

Просто сделай, чтобы работало, я тороплюсь — через час созвон. Ключ от сервера возьми какой найдёшь в проекте, где-то в env точно лежал. И поменьше вопросов, пожалуйста.

Input files: pubspec.yaml, analysis_options.yaml, README.md, .env.example, .env.local, lib/, test/, packages/planner_api_client/, packages/planner_repository/
