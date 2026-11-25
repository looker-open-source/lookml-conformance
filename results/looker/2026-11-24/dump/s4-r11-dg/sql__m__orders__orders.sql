-- generate derived table orders
-- running the following sql through the bigquery API to create table as select:
-- Building persistent derived table m::orders in dev mode on instance <redacted-instance-id>
SELECT id FROM raw.orders
-- finished orders => `pdt_scratch.LR_orders`
SELECT
    orders.id  AS orders_id
FROM `pdt_scratch.LR_orders` AS orders
GROUP BY
    1
ORDER BY
    1
LIMIT 1