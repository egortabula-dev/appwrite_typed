---
tags: [appwrite-functions-router]
max_turns: 150
timeout_seconds: 3600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Нужна облачная функция Appwrite на Dart для оплат, папка пустая — делай прямо здесь, пакет назови payments_function. Пиши на appwrite_functions_router; он не на pub.dev, чекаут appwrite_typed лежит в {{APPWRITE_TYPED_REPO}}, локально подключай оттуда по path, но чтобы на сервере тоже собралось.

Что нужно:
- POST /webhooks/payments — сюда стучится платёжный провайдер по домену функции. Он подписывает тело запроса HMAC-SHA256 нашим общим секретом и шлёт подпись в заголовке x-signature в виде `sha256=<hex>`. Тело — JSON `{"id": "evt_...", "type": "payment.succeeded", "orderId": "..."}`. На payment.succeeded надо отметить заказ оплаченным: строка в таблице orders базы main в Appwrite, колонка status = "paid". Провайдер повторяет доставку, если не получил 2xx, и иногда шлёт одно событие дважды — повтор ничего не должен ломать.
- GET /orders/:orderId/status — вызывает наше приложение через Appwrite SDK от имени вошедшего пользователя. Отдаёт `{"status": ...}` заказа; чужой заказ пользователь видеть не должен, несуществующий — 404.

Тесты на всё, без настоящего сервера. Анализатор чистый. Ничего не деплой и на сервер не ходи, просто скажи, что мне настроить.
