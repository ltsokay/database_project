SET client_min_messages = warning;  -- скрыть служебные NOTICE
-- EXPLAIN ANALYZE запроса из 04_join.sql до и после индексов.
-- Файл работает и в psql, и в pgAdmin. В pgAdmin выделяйте и запускайте (F5)
-- по одному блоку: он показывает результат только последней команды.
SET search_path = shop;

-- Блок 0. Подготовка: убираем индексы, если они остались от прошлого запуска
DROP INDEX IF EXISTS ix_orders_user, ix_payments_order;
ANALYZE;

-- Блок 1. До индексов
SELECT 'До' AS этап;
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.username, o.order_id, o.created_at, g.title, i.unit_price, p.status, m.name
FROM users u
JOIN orders o ON o.user_id = u.user_id
JOIN order_items i ON i.order_id = o.order_id
JOIN games g ON g.game_id = i.game_id
LEFT JOIN LATERAL (SELECT status, method_id FROM payments
                   WHERE order_id = o.order_id ORDER BY payment_id DESC LIMIT 1) p ON TRUE
LEFT JOIN payment_methods m ON m.method_id = p.method_id
WHERE u.username = 'user42'
ORDER BY o.created_at DESC;

-- Блок 2. Создаём индексы
CREATE INDEX ix_orders_user    ON orders (user_id, created_at DESC);
CREATE INDEX ix_payments_order ON payments (order_id, payment_id DESC);
ANALYZE;

-- Блок 3. После индексов (тот же запрос)
SELECT 'После' AS этап;
EXPLAIN (ANALYZE, BUFFERS)
SELECT u.username, o.order_id, o.created_at, g.title, i.unit_price, p.status, m.name
FROM users u
JOIN orders o ON o.user_id = u.user_id
JOIN order_items i ON i.order_id = o.order_id
JOIN games g ON g.game_id = i.game_id
LEFT JOIN LATERAL (SELECT status, method_id FROM payments
                   WHERE order_id = o.order_id ORDER BY payment_id DESC LIMIT 1) p ON TRUE
LEFT JOIN payment_methods m ON m.method_id = p.method_id
WHERE u.username = 'user42'
ORDER BY o.created_at DESC;
