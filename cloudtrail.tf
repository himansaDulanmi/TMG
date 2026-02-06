# cloudtrail.tf

data "aws_caller_identity" "current" {}

# 1. S3 Bucket for Logs
resource "aws_s3_bucket" "cloudtrail_logs" {
  bucket        = "tmg-cloudtrail-logs-${data.aws_caller_identity.current.account_id}"
  force_destroy = true
}

# 2. S3 Bucket Policy (Crucial for CloudTrail to have permission to write)
resource "aws_s3_bucket_policy" "cloudtrail_policy" {
  bucket = aws_s3_bucket.cloudtrail_logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail_logs.arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = { Service = "cloudtrail.amazonaws.com" }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail_logs.arn}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
        Condition = {
          StringEquals = { "s3:x-amz-acl" = "bucket-owner-full-control" }
        }
      }
    ]
  })
}

# 3. The CloudTrail itself
resource "aws_cloudtrail" "main_trail" {
  name                          = "tmg-management-trail"
  s3_bucket_name                = aws_s3_bucket.cloudtrail_logs.id
  include_global_service_events = true
  is_multi_region_trail         = false # Stay in Singapore to save cost
  enable_logging                = true

  depends_on = [aws_s3_bucket_policy.cloudtrail_policy]
}

