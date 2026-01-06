# --- IAM Role for Glue ---
resource "aws_iam_role" "glue_role" {
  name = "${var.project_name}-glue-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "glue.amazonaws.com"
      }
    }]
  })
}

# --- IAM Policy (Least Privilege) ---
resource "aws_iam_policy" "glue_s3_policy" {
  name        = "${var.project_name}-glue-s3-access"
  description = "Allow Glue to read raw and write processed data"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.raw_zone.arn,
          "${aws_s3_bucket.raw_zone.arn}/*",
          aws_s3_bucket.processed_zone.arn,
          "${aws_s3_bucket.processed_zone.arn}/*",
          aws_s3_bucket.scripts.arn,
          "${aws_s3_bucket.scripts.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_s3_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = aws_iam_policy.glue_s3_policy.arn
}

# --- AWS Glue Job Definition ---
resource "aws_glue_job" "etl_job" {
  name     = "${var.project_name}-pii-anonymizer"
  role_arn = aws_iam_role.glue_role.arn
  glue_version = "4.0"
  worker_type  = "G.1X" # Cost effective for portfolio
  number_of_workers = 2

  command {
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/scripts/glue_transform_job_v5.py"
    python_version  = "3"
  }

  default_arguments = {
    "--S3_INPUT_PATH"  = "s3://${aws_s3_bucket.raw_zone.bucket}/"
    "--S3_OUTPUT_PATH" = "s3://${aws_s3_bucket.processed_zone.bucket}/curated/"
    "--job-language"   = "python"
  }
}