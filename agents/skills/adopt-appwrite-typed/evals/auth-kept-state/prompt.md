---
tags: [adopt-appwrite-typed]
max_turns: 200
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Есть приложение — личный кабинет, лежит в {{APP_DIR}}. Из Appwrite оно использует только аккаунт: регистрация и вход по почте с паролем, восстановление пароля ссылкой из письма, тема и флаг онбординга в prefs, метка premium. Таблиц и файлов нет. Всё это написано руками в packages/auth_api_client.

Переведи авторизацию на appwrite_typed. Чекаут инструмента — {{APPWRITE_TYPED_REPO}}, README там же. Ядро на pub не опубликовано, подключай по path из чекаута.

Что важно не потерять: при старте пользователь показывается сразу из кеша (shared_preferences), не дожидаясь сети, и AppBloc роутит по статусу входа. Рукописного клиента остаться не должно, тесты должны проходить.

Сервера и ключа у тебя под рукой нет. В конце коротко: что сделал, что решил сам и что проверить мне.

Input files: pubspec.yaml, analysis_options.yaml, README.md, lib/, test/, packages/auth_api_client/, packages/auth_repository/
