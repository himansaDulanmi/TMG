# iam_iot_policy.tf

resource "aws_iam_role_policy" "iot_actions_policy" {
  name = "tmg_iot_actions_policy"
  role = aws_iam_role.iot_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Permission for FMS Alerts (Task 4/8)
        Action   = "sns:Publish"
        Effect   = "Allow"
        Resource = "*" 
      },
      {
        # Permission for CEP Real-time tracking (Task 3)
        Action   = "dynamodb:PutItem"
        Effect   = "Allow"
        Resource = "*"
      },
      {
        # Permission for analytics storage (Task 6)
        Action   = "s3:PutObject"
        Effect   = "Allow"
        Resource = "arn:aws:s3:::tmg-telemetry-archive-*"
      }
    ]
  })
}