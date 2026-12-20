-- Топ-5 игр по выручке и их средняя оценка
SET search_path = shop;
WITH sales AS (
    SELECT i.game_id, COUNT(*) AS copies_sold, SUM(i.unit_price) AS revenue
    FROM order_items i
    JOIN payments p ON p.order_id = i.order_id AND p.status = 'paid'
    GROUP BY i.game_id
),
ratings AS (
    SELECT game_id, ROUND(AVG(rating),2) AS avg_rating, COUNT(*) AS reviews_cnt
    FROM reviews GROUP BY game_id
)
SELECT g.title, s.copies_sold, s.revenue, r.avg_rating, r.reviews_cnt
FROM sales s
JOIN games g USING (game_id)
LEFT JOIN ratings r USING (game_id)
ORDER BY s.revenue DESC, g.title
LIMIT 5;
