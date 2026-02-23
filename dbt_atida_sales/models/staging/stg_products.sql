{{ config(materialized='view') }}

SELECT DISTINCT
    JSON_VALUE(item, "$.product_id") AS product_id,
    JSON_VALUE(item, "$.category") AS category,
    JSON_VALUE(item, "$.brand") AS brand
FROM {{ source('raw', 'orders') }},
UNNEST(JSON_QUERY_ARRAY(data, "$.items")) AS item