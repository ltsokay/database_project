SET client_min_messages = warning;  -- скрыть служебные NOTICE
-- Интернет-магазин цифровых игр. PostgreSQL 12+
DROP SCHEMA IF EXISTS shop CASCADE;
CREATE SCHEMA shop;
SET search_path = shop;

CREATE TABLE countries (
    country_id   SERIAL PRIMARY KEY,
    name         VARCHAR(60) NOT NULL UNIQUE
);

CREATE TABLE users (
    user_id       SERIAL PRIMARY KEY,
    username      VARCHAR(40)  NOT NULL UNIQUE,
    email         VARCHAR(120) NOT NULL UNIQUE CHECK (email LIKE '%_@_%._%'),
    country_id    INT NOT NULL REFERENCES countries,
    registered_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE developers (
    developer_id SERIAL PRIMARY KEY,
    name         VARCHAR(100) NOT NULL UNIQUE,
    country_id   INT NOT NULL REFERENCES countries
);

CREATE TABLE games (
    game_id      SERIAL PRIMARY KEY,
    developer_id INT NOT NULL REFERENCES developers,
    title        VARCHAR(150) NOT NULL,
    release_date DATE NOT NULL,
    price        NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    UNIQUE (developer_id, title)
);

CREATE TABLE genres (
    genre_id SERIAL PRIMARY KEY,
    name     VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE game_genres (
    game_id    INT NOT NULL REFERENCES games ON DELETE CASCADE,
    genre_id   INT NOT NULL REFERENCES genres,
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (game_id, genre_id)
);
-- не более одного основного жанра у игры
CREATE UNIQUE INDEX ux_game_primary_genre ON game_genres (game_id) WHERE is_primary;

CREATE TABLE orders (
    order_id   SERIAL PRIMARY KEY,
    user_id    INT NOT NULL REFERENCES users,
    created_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE order_items (
    order_id   INT NOT NULL REFERENCES orders ON DELETE CASCADE,
    game_id    INT NOT NULL REFERENCES games,
    unit_price NUMERIC(10,2) NOT NULL CHECK (unit_price >= 0), -- цена на момент покупки
    PRIMARY KEY (order_id, game_id)
);

CREATE TABLE payment_methods (
    method_id SERIAL PRIMARY KEY,
    name      VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    order_id   INT NOT NULL REFERENCES orders ON DELETE CASCADE,
    method_id  INT NOT NULL REFERENCES payment_methods,
    status     VARCHAR(10) NOT NULL CHECK (status IN ('pending','paid','failed','refunded')),
    paid_at    TIMESTAMP,
    CHECK ((status IN ('paid','refunded')) = (paid_at IS NOT NULL))
);
-- у заказа может быть несколько попыток, но только одна успешная
CREATE UNIQUE INDEX ux_payment_one_paid ON payments (order_id) WHERE status = 'paid';

CREATE TABLE reviews (
    review_id  SERIAL PRIMARY KEY,
    user_id    INT NOT NULL REFERENCES users,
    game_id    INT NOT NULL REFERENCES games,
    rating     SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 10),
    body       TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT now(),
    UNIQUE (user_id, game_id)
);

-- Дополнительно: отзыв может оставить только купивший игру
CREATE FUNCTION check_review_purchase() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM shop.orders o
        JOIN shop.order_items i USING (order_id)
        JOIN shop.payments p USING (order_id)
        WHERE o.user_id = NEW.user_id AND i.game_id = NEW.game_id AND p.status = 'paid'
    ) THEN
        RAISE EXCEPTION 'Пользователь % не покупал игру %', NEW.user_id, NEW.game_id;
    END IF;
    RETURN NEW;
END $$;

CREATE TRIGGER trg_review_purchase BEFORE INSERT OR UPDATE OF user_id, game_id ON reviews
FOR EACH ROW EXECUTE FUNCTION check_review_purchase();
