{{ config(materialized='view') }}

SELECT
    JSON_VALUE(data, "$.order.order_id") AS order_id,
    JSON_VALUE(data, "$.order.customer_id") AS customer_id,
    CAST(JSON_VALUE(data, "$.order.order_date") AS TIMESTAMP) AS order_date,
    CAST(JSON_VALUE(data, "$.order.total_amount") AS FLOAT64) AS total_amount,
    JSON_VALUE(data, "$.order.status") AS status,
    JSON_VALUE(data, "$.order.payment_type") AS payment_type
FROM {{ source('raw', 'orders') }}