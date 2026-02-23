# 🛒 Atida Sales — End-to-End Data Pipeline

> A fully automated, cloud-native data pipeline that simulates e-commerce sales events, streams them in real-time to BigQuery, transforms them with dbt, and exposes analytical dashboards in Power BI.

---

## 📐 Architecture Overview

```
Python Generator → Pub/Sub → Dataflow (Apache Beam) → BigQuery (raw) → dbt → BigQuery (marts) → Power BI
```

| Layer | Technology | Role |
|-------|-----------|------|
| **Ingestion** | `generator.py` + Google Cloud Pub/Sub | Simulates historical sales events and publishes them as JSON messages |
| **Streaming** | Apache Beam / Google Dataflow (`dataflow.py`) | Reads from Pub/Sub, parses JSON, adds ingestion timestamp, writes to BigQuery |
| **Storage** | BigQuery — `raw.orders` | Stores raw JSON payloads with ingestion metadata |
| **Transformation** | dbt (`dbt_atida_sales`) | Stages and models data into clean analytical tables |
| **Orchestration** | Apache Airflow / Cloud Composer (`sales_dag.py`) | Schedules and monitors the dbt pipeline daily |
| **Visualisation** | Power BI (`Dashboard.pbix`) | Business dashboards for management reporting |

![Pipeline Architecture](images/architecture.png)

---

## 📁 Project Structure

```
sales/
├── generator.py            # Sales event simulator — publishes to Pub/Sub
├── dataflow.py             # Apache Beam streaming pipeline — Pub/Sub → BigQuery
├── sales_dag.py            # Airflow DAG — schedules the dbt pipeline
├── .env                    # Environment variables (not committed)
├── 
└── dbt_atida_sales/        # dbt project
    ├── models/
    │   ├── staging/        # Raw data cleaning & typing (views)
    │   │   ├── stg_orders.sql
    │   │   ├── stg_customers.sql
    │   │   ├── stg_products.sql
    │   │   └── stg_order_items.sql
    │   └── marts/          # Analytical models (tables & views)
    │       ├── core/
    │       │   ├── monthly_sales_report.sql   # Management monthly KPIs
    │       │   └── cohort_engagement.sql      # Customer cohort retention
    │       └── realtime/
    │           ├── realtime_metrics.sql       # Granular real-time sales view
    │           └── daily_performance.sql      # Lightweight 
    └── dbt_project.yml
```


## 📊 dbt Models

### Staging layer (`views`)

| Model | Description |
|-------|-------------|
| `stg_orders` | Parsed and typed orders — includes `unique` and `not_null` tests |
| `stg_customers` | Deduplicated customers with country and signup date |
| `stg_products` | Deduplicated product catalogue with category and brand |
| `stg_order_items` | Flattened order line items with price and quantity |

### Marts layer (`tables` + `views`)

| Model | Type | Description |
|-------|------|-------------|
| `monthly_sales_report` | Table | Monthly KPIs: revenue, active customers (6-month rolling), cancellation rate, top payment method, top 5 categories |
| `cohort_engagement` | Table | Cohort retention: tracks customer activity month by month since their first order |
| `realtime_metrics` | View | Granular daily breakdown by country, category, brand and payment type |
| `daily_performance` | View | Lightweight daily order count and revenue by country |

---

## 🔄 Airflow DAG — `atida_sales`

The DAG runs **monthly** and chains three dbt tasks:

```
test_staging_data_quality → run_marts_models → test_marts_business_logic
```

Deployed on **Google Cloud Composer** with the dbt project stored at:
`/home/airflow/gcs/dags/atida_dbt`

---

## 📈 Dashboards

### Monthly Management Report
> Monthly KPIs: completed revenue, cancellation rate, active customers, cohort retention and average spend per customer.

![Monthly Management Report](images/monthly_report.png)

### Real-Time Sales Metrics
> Granular view of sales by date, country, product category and brand — updated in real time from the streaming pipeline.

![Real-Time Sales Metrics](images/real_time_report.png)

---

