-- Помесячная выручка по жанрам: ранг, изменение к прошлому месяцу, нарастающий итог
SET search_path = shop;
WITH monthly AS (
    SELECT date_trunc('month', p.paid_at)::date AS month, gn.name AS genre, SUM(i.unit_price) AS revenue
    FROM payments p
    JOIN order_items i  ON i.order_id = p.order_id
    JOIN game_genres gg ON gg.game_id = i.game_id AND gg.is_primary
    JOIN genres gn      ON gn.genre_id = gg.genre_id
    WHERE p.status = 'paid'
    GROUP BY 1, 2
)
SELECT month, genre, revenue,
       RANK() OVER (PARTITION BY month ORDER BY revenue DESC)     AS rank_in_month,
       revenue - LAG(revenue) OVER (PARTITION BY genre ORDER BY month) AS diff_prev_month,
       SUM(revenue) OVER (PARTITION BY genre ORDER BY month)      AS running_total
FROM monthly
ORDER BY month, rank_in_month;
