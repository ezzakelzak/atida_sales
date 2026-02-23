{{ config(materialized='view', schema='marts') }}

-- Real-time sales metrics view: joins orders, customers, items and products
-- to provide a granular, per-day breakdown of revenue by country, category, brand and payment type.
-- Materialized as a view so it always reflects the latest ingested data.

-- Step 1: Flatten the order data by joining all staging tables into one enriched row per order-item
WITH order_details AS (
    SELECT 
        o.order_id,
        o.order_date,
        o.total_amount,
        o.payment_type,
        c.country,
        p.category, 
        p.brand,
        (i.price * i.quantity) as item_revenue
    FROM {{ ref('stg_orders') }} o
    JOIN {{ ref('stg_customers') }} c ON o.customer_id = c.customer_id
    JOIN {{ ref('stg_order_items') }} i ON o.order_id = i.order_id
    JOIN {{ ref('stg_products') }} p ON i.product_id = p.product_id 
)

-- Final: aggregate by day, country, category, brand and payment type
-- to compute order count, total revenue and average order value
SELECT 
    date(order_date) as sales_date,
    country,
    category,
    brand,
    payment_type,
    count(distinct order_id) as nb_orders,
    sum(item_revenue) as total_revenue,
    round(safe_divide(sum(item_revenue), count(distinct order_id)), 2) as avg_order_value
FROM order_details
GROUP BY 1, 2, 3, 4, 5