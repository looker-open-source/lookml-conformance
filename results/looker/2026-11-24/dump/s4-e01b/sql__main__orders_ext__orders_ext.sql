SELECT
    orders_ext.extra  AS orders_ext_extra
FROM analytics.orders_clean  AS orders_ext
GROUP BY
    1
ORDER BY
    1
LIMIT 1