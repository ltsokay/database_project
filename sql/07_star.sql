SET client_min_messages = warning;  -- скрыть служебные NOTICE
-- Схема «звезда». Зерно факта: одна игра в одном оплаченном заказе
DROP SCHEMA IF EXISTS dwh CASCADE;
CREATE SCHEMA dwh;

CREATE TABLE dwh.dim_date (
    date_key INT PRIMARY KEY, full_date DATE NOT NULL UNIQUE,
    day SMALLINT NOT NULL, month SMALLINT NOT NULL, quarter SMALLINT NOT NULL, year SMALLINT NOT NULL
);
CREATE TABLE dwh.dim_user (
    user_key INT PRIMARY KEY, username VARCHAR(40) NOT NULL,
    country VARCHAR(60) NOT NULL, registered_on DATE NOT NULL
);
CREATE TABLE dwh.dim_game (
    game_key INT PRIMARY KEY, title VARCHAR(150) NOT NULL, genre VARCHAR(50) NOT NULL,
    developer VARCHAR(100) NOT NULL, developer_country VARCHAR(60) NOT NULL, release_date DATE NOT NULL
);
CREATE TABLE dwh.dim_payment_method (method_key INT PRIMARY KEY, name VARCHAR(40) NOT NULL);
CREATE TABLE dwh.fact_sales (
    order_id   INT NOT NULL,
    date_key   INT NOT NULL REFERENCES dwh.dim_date,
    user_key   INT NOT NULL REFERENCES dwh.dim_user,
    game_key   INT NOT NULL REFERENCES dwh.dim_game,
    method_key INT NOT NULL REFERENCES dwh.dim_payment_method,
    amount     NUMERIC(10,2) NOT NULL CHECK (amount >= 0),
    PRIMARY KEY (order_id, game_key)
);

INSERT INTO dwh.dim_date
SELECT to_char(d,'YYYYMMDD')::int, d::date, EXTRACT(day FROM d), EXTRACT(month FROM d),
       EXTRACT(quarter FROM d), EXTRACT(year FROM d)
FROM generate_series((SELECT min(paid_at)::date FROM shop.payments),
                     (SELECT max(paid_at)::date FROM shop.payments), interval '1 day') d;
INSERT INTO dwh.dim_user
SELECT u.user_id, u.username, c.name, u.registered_at::date
FROM shop.users u JOIN shop.countries c USING (country_id);
INSERT INTO dwh.dim_game
SELECT g.game_id, g.title, gn.name, d.name, c.name, g.release_date
FROM shop.games g
JOIN shop.developers d USING (developer_id)
JOIN shop.countries c ON c.country_id = d.country_id
JOIN shop.game_genres gg ON gg.game_id = g.game_id AND gg.is_primary
JOIN shop.genres gn ON gn.genre_id = gg.genre_id;
INSERT INTO dwh.dim_payment_method SELECT method_id, name FROM shop.payment_methods;
INSERT INTO dwh.fact_sales
SELECT o.order_id, to_char(p.paid_at,'YYYYMMDD')::int, o.user_id, i.game_id, p.method_id, i.unit_price
FROM shop.orders o
JOIN shop.order_items i USING (order_id)
JOIN shop.payments p ON p.order_id = o.order_id AND p.status = 'paid';

-- Пример: выручка по кварталам и жанрам
SELECT d.year, d.quarter, g.genre, SUM(f.amount) AS revenue
FROM dwh.fact_sales f
JOIN dwh.dim_date d USING (date_key)
JOIN dwh.dim_game g USING (game_key)
GROUP BY d.year, d.quarter, g.genre
ORDER BY d.year, d.quarter, revenue DESC;

-- Контроль загрузки: суммы должны совпадать
SELECT (SELECT SUM(amount) FROM dwh.fact_sales) AS dwh_total,
       (SELECT SUM(i.unit_price) FROM shop.order_items i
        JOIN shop.payments p USING (order_id) WHERE p.status='paid') AS oltp_total;
