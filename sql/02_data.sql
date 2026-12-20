-- Тестовые (синтетические) данные
SET search_path = shop;
SELECT setseed(0.42);

INSERT INTO countries(name) VALUES ('Россия'),('США'),('Япония'),('Польша'),('Финляндия'),('Канада');
INSERT INTO genres(name) VALUES ('RPG'),('Шутер'),('Стратегия'),('Симулятор'),('Инди'),('Гонки');
INSERT INTO payment_methods(name) VALUES ('Карта'),('СБП'),('Электронный кошелёк');

INSERT INTO users(username,email,country_id,registered_at)
SELECT 'user'||g, 'user'||g||'@example.com', 1+(g%6), timestamp '2024-01-01' + random()*interval '365 days'
FROM generate_series(1,1000) g;

INSERT INTO developers(name,country_id) SELECT 'Studio '||g, 1+(g%6) FROM generate_series(1,10) g;

INSERT INTO games(developer_id,title,release_date,price)
SELECT 1+(g%10), 'Game '||g, date '2018-01-01' + (random()*500)::int, (199 + (random()*28)::int*100)
FROM generate_series(1,50) g;

INSERT INTO game_genres SELECT game_id, 1+(game_id%6), TRUE FROM games;
INSERT INTO game_genres SELECT game_id, 1+((game_id+2)%6), FALSE FROM games WHERE game_id%2=0;

INSERT INTO orders(user_id,created_at)
SELECT 1+floor(random()*1000)::int, timestamp '2025-01-01' + random()*interval '700 days'
FROM generate_series(1,20000);

-- 1-3 позиции в заказе: каждый 3-й и каждый 5-й заказ получает дополнительную игру
INSERT INTO order_items(order_id,game_id,unit_price)
SELECT o.order_id, g.game_id, g.price
FROM orders o
CROSS JOIN LATERAL generate_series(1, 1 + (o.order_id % 3 = 0)::int + (o.order_id % 5 = 0)::int) AS k(pos)
JOIN games g ON g.game_id = 1 + ((o.order_id * 7 + k.pos * 13 + (o.order_id * k.pos) % 11) % 50)
ON CONFLICT DO NOTHING;

-- неудачная первая попытка у части заказов
INSERT INTO payments(order_id,method_id,status)
SELECT order_id, 1+(order_id%3), 'failed' FROM orders WHERE order_id%20=0;

INSERT INTO payments(order_id,method_id,status,paid_at)
SELECT order_id, 1+(order_id%3),
       CASE WHEN order_id%50=1 THEN 'pending' WHEN order_id%97=0 THEN 'refunded' ELSE 'paid' END,
       CASE WHEN order_id%50=1 THEN NULL ELSE created_at + interval '2 minutes' END
FROM orders WHERE order_id%33<>0;   -- часть заказов брошена без оплаты

INSERT INTO reviews(user_id,game_id,rating,created_at)
SELECT o.user_id, i.game_id, 1+floor(random()*10)::int, o.created_at + interval '3 days'
FROM orders o JOIN order_items i USING(order_id) JOIN payments p USING(order_id)
WHERE p.status='paid' AND o.order_id%15=0
ON CONFLICT DO NOTHING;

ANALYZE;
