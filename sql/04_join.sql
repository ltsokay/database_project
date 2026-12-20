-- История покупок пользователя со статусом оплаты
SET search_path = shop;
SELECT u.username, o.order_id, o.created_at, g.title, i.unit_price,
       COALESCE(p.status, 'не оплачен') AS payment_status, m.name AS method
FROM users u
INNER JOIN orders o      ON o.user_id = u.user_id
INNER JOIN order_items i ON i.order_id = o.order_id
INNER JOIN games g       ON g.game_id = i.game_id
LEFT JOIN LATERAL (               -- только последняя попытка оплаты
    SELECT status, method_id FROM payments
    WHERE order_id = o.order_id
    ORDER BY payment_id DESC LIMIT 1
) p ON TRUE
LEFT JOIN payment_methods m ON m.method_id = p.method_id
WHERE u.username = 'user42'
ORDER BY o.created_at DESC;
