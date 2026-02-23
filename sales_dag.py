from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime, timedelta


DBT_PROJECT_DIR = "/home/airflow/gcs/dags/atida_dbt"

default_args = {
    'owner': 'data_engineering',
    'depends_on_past': False,
    'start_date': datetime(2026, 2, 22),
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

with DAG(
    'atida_sales',
    default_args=default_args,
    description='End-to-end dbt pipeline: Staging Tests -> Marts Run -> Marts Tests',
    schedule_interval='@monthly',
    catchup=False,
) as dag:

   
    dbt_exec = f"cd {DBT_PROJECT_DIR} && dbt"

    # Task 1: Data Quality Check on Staging
    check_staging = BashOperator(
        task_id='test_staging_data_quality',
        bash_command=f"{dbt_exec} test --select staging --profiles-dir ."
    )

    # Task 2: Build Analytical Models (Marts)
    run_marts = BashOperator(
        task_id='run_marts_models',
        bash_command=f"{dbt_exec} run --select marts --profiles-dir ."
    )

    # Task 3: Final Business Logic Validation
    check_marts = BashOperator(
        task_id='test_marts_business_logic',
        bash_command=f"{dbt_exec} test --select marts --profiles-dir ."
    )

    # Workflow Dependency
    check_staging >> run_marts >> check_marts