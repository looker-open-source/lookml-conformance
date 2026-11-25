SELECT
    orders.id  AS orders_id
FROM raw.orders  AS orders
GROUP BY
    1
ORDER BY
    1
LIMIT 1