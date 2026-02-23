{{ config(materialized='table', schema='marts') }}

-- Cohort retention analysis: tracks purchasing behaviour of customer groups
-- over time based on the month they first placed an order (acquisition month).

-- Step 1: Determine each customer's acquisition month (month of their first order)
WITH first_orders AS (
    SELECT 
        customer_id,
        MIN(DATE_TRUNC(CAST(order_date AS DATE), MONTH)) AS acquisition_month
    FROM {{ ref('stg_orders') }}
    GROUP BY 1
),

-- Step 2: For each cohort (acquisition_month), compute activity metrics per subsequent month.
-- month_number = how many months after acquisition the activity occurred.
cohort_activity AS (
    SELECT
        f.acquisition_month,
        DATE_TRUNC(CAST(o.order_date AS DATE), MONTH) AS activity_month,
        DATE_DIFF(DATE_TRUNC(CAST(o.order_date AS DATE), MONTH), f.acquisition_month, MONTH) AS month_number,
        COUNT(DISTINCT o.customer_id) AS active_customers,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(o.total_amount) AS total_revenue
    FROM first_orders f
    JOIN {{ ref('stg_orders') }} o ON f.customer_id = o.customer_id
    GROUP BY 1, 2, 3
),

-- Step 3: Count the total number of customers in each cohort (used to normalise spend)
cohort_sizes AS (
    SELECT acquisition_month, COUNT(customer_id) as cohort_size
    FROM first_orders
    GROUP BY 1
)

-- Final: enrich cohort activity with cohort size and compute average spend per customer
SELECT 
    a.*,
    s.cohort_size,
    ROUND(SAFE_DIVIDE(a.total_revenue, s.cohort_size), 2) AS avg_spend_per_customer
FROM cohort_activity a
JOIN cohort_sizes s ON a.acquisition_month = s.acquisition_month
ORDER BY 1, 3