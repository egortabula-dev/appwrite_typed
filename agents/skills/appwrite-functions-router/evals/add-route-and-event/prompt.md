---
tags: [appwrite-functions-router]
max_turns: 120
timeout_seconds: 2400
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Это notes_function — облачная функция Appwrite на Dart для нашего приложения заметок, написана на appwrite_functions_router. Пакеты роутера лежат в чекауте appwrite_typed: {{APPWRITE_TYPED_REPO}}.

Надо добавить удаление заметки: DELETE /notes/:noteId. Удалять может только автор: чужая заметка — 403, несуществующая — 404, без входа — 401, удалили — 204. И ещё: когда пользователя удаляют в Appwrite, все его заметки должны удаляться сами.

Тесты на всё это обязательно, старые тесты не ломай. Ничего не деплой, на сервер не ходи.

Input files: pubspec.yaml, analysis_options.yaml, README.md, .gitignore, lib/, test/
