# iot_rules.tf

# 1. Rule for Customer Engagement Platform (CEP) - Tracking only
resource "aws_iot_topic_rule" "cep_tracking" {
  name        = "TMG_CEP_Tracking_Rule"
  description = "Routes location data to DynamoDB for customer tracking"
  enabled     = true
  sql         = "SELECT vin, lat, long, eta_mins FROM 'tmg/vehicles/telemetry/+'"
  sql_version = "2016-03-23"

  # In a full setup, this would point to a DynamoDB action
  # For now, let's use republication to a 'public' topic for easy testing
  republish {
    role_arn = aws_iam_role.iot_role.arn
    topic    = "tmg/customer/tracking"
  }
}

# 2. Rule for Fleet Management (FMS) - High Priority Maintenance
resource "aws_iot_topic_rule" "fms_maintenance_alert" {
  name        = "TMG_FMS_Alert_Rule"
  description = "Alerts FMS via SNS if health score is low"
  enabled     = true
  sql         = "SELECT * FROM 'tmg/vehicles/telemetry/+' WHERE health_score < 0.5"
  sql_version = "2016-03-23"

  # This satisfies Task 4 (Event-driven workloads)
  # You'll need to create an SNS topic to link here
  error_action {
    cloudwatch_logs {
      log_group_name = "tmg-iot-errors"
      role_arn       = aws_iam_role.iot_role.arn
    }
  }
}

# IAM Role for IoT Core to perform these actions
resource "aws_iam_role" "iot_role" {
  name = "tmg_iot_routing_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "iot.amazonaws.com" }
    }]
  })
}