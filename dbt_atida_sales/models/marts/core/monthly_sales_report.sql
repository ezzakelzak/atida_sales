{{ config(materialized='table', schema='marts') }}

-- Monthly consolidated sales report for management.
-- Aggregates revenue, active customers, cancellation rate,
-- most used payment method, and top 5 product categories per month.

-- Step 1: Core order metrics per month (revenue, completed vs cancelled orders)
WITH monthly_metrics AS (
    SELECT
        DATE_TRUNC(CAST(order_date AS DATE), MONTH) AS report_month,
        SUM(CASE WHEN status = 'completed' THEN total_amount ELSE 0 END) AS total_revenue_completed,
        COUNT(DISTINCT CASE WHEN status = 'completed' THEN order_id END) AS completed_orders,
        COUNT(DISTINCT order_id) AS total_orders,
        COUNT(DISTINCT CASE WHEN status = 'cancelled' THEN order_id END) AS cancelled_orders
    FROM {{ ref('stg_orders') }}
    GROUP BY 1
),

-- Step 2: One row per (month, customer) — used as the base for the rolling 6-month window
monthly_active_users AS (
    SELECT 
        DATE_TRUNC(CAST(order_date AS DATE), MONTH) as report_month,
        customer_id
    FROM {{ ref('stg_orders') }}
    GROUP BY 1, 2
),

-- Step 3: For each month, count distinct customers who ordered in the past 6 months (rolling window via self-join)
active_customers_6m AS (
    SELECT 
        m1.report_month,
        COUNT(DISTINCT m2.customer_id) AS active_customers_last_6m
    FROM monthly_metrics m1
    LEFT JOIN monthly_active_users m2 
        ON m2.report_month BETWEEN DATE_SUB(m1.report_month, INTERVAL 6 MONTH) AND m1.report_month
    GROUP BY 1
),

-- Step 4: Rank payment methods by usage per month to identify the most popular one
top_payment AS (
    SELECT 
        report_month,
        payment_type,
        RANK() OVER(PARTITION BY report_month ORDER BY cnt DESC) as rnk
    FROM (
        SELECT 
            DATE_TRUNC(CAST(order_date AS DATE), MONTH) as report_month,
            payment_type,
            COUNT(*) as cnt
        FROM {{ ref('stg_orders') }}
        WHERE status = 'completed'
        GROUP BY 1, 2
    )
),

-- Step 5: Revenue per category per month, joining orders, items and products
top_5_categories_raw AS (
    SELECT 
        DATE_TRUNC(CAST(o.order_date AS DATE), MONTH) as report_month,
        p.category,
        SUM(i.price * i.quantity) as category_revenue
    FROM {{ ref('stg_orders') }} o
    JOIN {{ ref('stg_order_items') }} i ON o.order_id = i.order_id
    JOIN {{ ref('stg_products') }} p ON i.product_id = p.product_id
    WHERE o.status = 'completed'
    GROUP BY 1, 2
),

-- Step 6: Rank categories by revenue within each month
top_5_categories_ranked AS (
    SELECT 
        report_month,
        category,
        RANK() OVER(PARTITION BY report_month ORDER BY category_revenue DESC) as cat_rank
    FROM top_5_categories_raw
),

-- Step 7: Aggregate the top 5 categories per month into a single comma-separated string
top_5_categories_final AS (
    SELECT 
        report_month,
        STRING_AGG(category, ', ' ORDER BY cat_rank) as top_5_product_categories
    FROM top_5_categories_ranked
    WHERE cat_rank <= 5
    GROUP BY 1
)

-- Final: join all CTEs to produce one management-ready row per month
SELECT 
    m.report_month,
    m.total_revenue_completed,
    a.active_customers_last_6m,
    ROUND(SAFE_DIVIDE(m.cancelled_orders, m.total_orders) * 100, 2) as cancellation_rate_pct,
    p.payment_type as most_used_payment_method,
    cat.top_5_product_categories
FROM monthly_metrics m
LEFT JOIN active_customers_6m a ON m.report_month = a.report_month
LEFT JOIN top_payment p ON m.report_month = p.report_month AND p.rnk = 1
LEFT JOIN top_5_categories_final cat ON m.report_month = cat.report_month
ORDER BY report_month DESC