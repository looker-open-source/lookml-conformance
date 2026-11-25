WITH orders AS (SELECT id FROM raw.orders WHERE note != ';' )
SELECT
    REGEXP_REPLACE(orders.note, ';', '')  AS orders_cleaned
FROM orders
GROUP BY
    1
ORDER BY
    1
LIMIT 1