import apache_beam as beam
from apache_beam.options.pipeline_options import PipelineOptions, GoogleCloudOptions, StandardOptions
import json
import datetime
import os
from dotenv import load_dotenv

load_dotenv()

def run():
    options = PipelineOptions()
    
    # GCP Configuration
    google_cloud_options = options.view_as(GoogleCloudOptions)
    google_cloud_options.project = os.getenv("PROJECT_ID")
    google_cloud_options.job_name = os.getenv("JOB_NAME")
    google_cloud_options.staging_location = os.getenv("STAGING_LOCATION")
    google_cloud_options.temp_location = os.getenv("TEMP_LOCATION")
    google_cloud_options.region = os.getenv("REGION")
    
    # Streaming mode required
    options.view_as(StandardOptions).streaming = True
    
    topic = os.getenv("TOPIC")
    output_table = os.getenv("OUTPUT_TABLE")

    with beam.Pipeline(options=options) as p:
        (
            p 
            | "Read from PubSub" >> beam.io.ReadFromPubSub(topic=topic)
            | "Parse JSON" >> beam.Map(lambda x: json.loads(x.decode('utf-8')))
            | "Add Ingestion Time" >> beam.Map(lambda x: {
                "data": json.dumps(x), 
                "ingestion_timestamp": datetime.datetime.utcnow().isoformat()
            })
            | "Write to BigQuery" >> beam.io.WriteToBigQuery(
                output_table,
                schema="data:JSON, ingestion_timestamp:TIMESTAMP",
                write_disposition=beam.io.BigQueryDisposition.WRITE_APPEND,
                create_disposition=beam.io.BigQueryDisposition.CREATE_IF_NEEDED
            )
        )

if __name__ == "__main__":
    run()