{{ config(materialized='view') }}

SELECT DISTINCT
    JSON_VALUE(data, "$.customer.customer_id") AS customer_id,
    JSON_VALUE(data, "$.customer.country") AS country,
    CAST(JSON_VALUE(data, "$.customer.signup_date") AS TIMESTAMP) AS signup_date
FROM {{ source('raw', 'orders') }}