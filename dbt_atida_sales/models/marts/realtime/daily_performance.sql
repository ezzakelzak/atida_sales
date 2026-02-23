{{ config(materialized='view', schema='marts') }}

-- Daily performance summary: lightweight view showing order count and revenue
-- per day and per country. Used for quick operational monitoring.
-- Joins stg_orders with stg_customers to enrich each order with the customer's country.
SELECT 
    date(order_date) as sales_date,
    country,
    count(distinct order_id) as nb_orders,
    sum(total_amount) as revenue
FROM {{ ref('stg_orders') }}
LEFT JOIN {{ ref('stg_customers') }} USING (customer_id)
GROUP BY 1, 2