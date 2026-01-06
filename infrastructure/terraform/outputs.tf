output "raw_bucket_name" {
  description = "The S3 Bucket for raw log ingestion"
  value       = aws_s3_bucket.raw_zone.id
}

output "processed_bucket_name" {
  description = "The S3 Bucket for curated Parquet data"
  value       = aws_s3_bucket.processed_zone.id
}

output "redshift_endpoint" {
  description = "The connection endpoint for the Redshift Warehouse"
  value       = aws_redshift_cluster.warehouse.endpoint
}

output "glue_job_name" {
  description = "The name of the ETL Job to trigger"
  value       = aws_glue_job.etl_job.name
}