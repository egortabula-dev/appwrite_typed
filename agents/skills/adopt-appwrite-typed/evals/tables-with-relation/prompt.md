---
tags: [adopt-appwrite-typed]
max_turns: 200
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Привет. Это наше приложение для менеджеров, заказы — лежит в {{APP_DIR}}. Дата-слой там написан руками: packages/orders_api_client поверх TablesDB, над ним orders_repository и кубит.

Хочу перевести его на appwrite_typed. Чекаут инструмента лежит в {{APPWRITE_TYPED_REPO}}, там README со всем описанием и примеры. Ядро на pub не опубликовано, подключай его по path из этого же чекаута.

Схему с сервера я уже забрал, она в корне приложения — schema.snapshot.json (база main, таблицы orders и customers).

Сделай перевод целиком: чтобы рукописного клиента не осталось, репозиторий и кубит работали на сгенерированном, анализатор был чистый, тесты проходили. И чтобы в CI схема сверялась с сервером — CI у нас пока нет, заведи как считаешь правильным.

Сервер сейчас недоступен и ключа у тебя нет. В конце напиши, что сделал и что осталось проверить мне.

Input files: pubspec.yaml, analysis_options.yaml, README.md, schema.snapshot.json, lib/, test/, packages/orders_api_client/, packages/orders_repository/
