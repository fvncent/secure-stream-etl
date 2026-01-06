# Random ID to ensure bucket names are globally unique
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# --- 1. Raw Data Landing Zone (Ingest) ---
resource "aws_s3_bucket" "raw_zone" {
  bucket = "${var.project_name}-raw-${random_id.bucket_suffix.hex}"
  force_destroy = true # For portfolio cleanup only; set false in prod
}

resource "aws_s3_bucket_server_side_encryption_configuration" "raw_encrypt" {
  bucket = aws_s3_bucket.raw_zone.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# --- 2. Processed Data (Parquet/Curated) ---
resource "aws_s3_bucket" "processed_zone" {
  bucket = "${var.project_name}-processed-${random_id.bucket_suffix.hex}"
  force_destroy = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "processed_encrypt" {
  bucket = aws_s3_bucket.processed_zone.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# --- 3. Scripts Bucket (Glue Code) ---
resource "aws_s3_bucket" "scripts" {
  bucket = "${var.project_name}-scripts-${random_id.bucket_suffix.hex}"
  force_destroy = true
}

# Upload the local script automatically (Infrastructure as Code automation)
resource "aws_s3_object" "glue_script" {
  bucket = aws_s3_bucket.scripts.id
  key    = "scripts/glue_transform_job_v5.py"
  source = "../../etl/scripts/glue_transform_job_v5.py"
  etag   = filemd5("../../etl/scripts/glue_transform_job_v5.py")
}