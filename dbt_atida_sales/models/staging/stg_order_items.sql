{{ config(materialized='view') }}

SELECT
    JSON_VALUE(data, "$.order.order_id") AS order_id,
    JSON_VALUE(item, "$.product_id") AS product_id,
    CAST(JSON_VALUE(item, "$.quantity") AS INT64) AS quantity,
    CAST(JSON_VALUE(item, "$.price") AS FLOAT64) AS price
FROM {{ source('raw', 'orders') }},
UNNEST(JSON_QUERY_ARRAY(data, "$.items")) AS item