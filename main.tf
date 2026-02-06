terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1" # Or your preferred region
  default_tags {
    tags = {
      Project     = "TransNova-TMG"
      Environment = "Production"
      ManagedBy   = "Terraform"
    }
  }
}

module "vpc" {
  source = "terraform-aws-modules/vpc/aws"

  name = "tmg-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-east-1a", "us-east-1b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]
  database_subnets = ["10.0.201.0/24", "10.0.202.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false # Multi-AZ Resilience
  enable_vpn_gateway = true  # For Task 7 (Hybrid Connectivity)

  tags = {
    Name = "TMG-Enterprise-VPC"
  }
}

module "vpc" {
  source = "terraform-aws-modules/vpc/aws"

  name = "tmg-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-east-1a", "us-east-1b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]
  database_subnets = ["10.0.201.0/24", "10.0.202.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = false # Multi-AZ Resilience
  enable_vpn_gateway = true  # For Task 7 (Hybrid Connectivity)

  tags = {
    Name = "TMG-Enterprise-VPC"
  }
}

# Encryption Key for GDPR Compliance (Task 4)
resource "aws_kms_key" "tmg_key" {
  description             = "TMG Master Encryption Key"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}

# ECS Execution Role
resource "aws_iam_role" "ecs_task_execution_role" {
  name = "tmg-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution_standard" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Web Security Group
resource "aws_security_group" "alb_sg" {
  name        = "tmg-alb-sg"
  vpc_id      = module.vpc.vpc_id
  description = "Allow HTTP/HTTPS inbound"

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ECS Cluster for Microservices
resource "aws_ecs_cluster" "tmg_cluster" {
  name = "tmg-microservices-cluster"
}

# ECS Fargate Service (example for Fleet Management System)
resource "aws_ecs_task_definition" "fms_task" {
  family                   = "fms-service"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn

  container_definitions = jsonencode([{
    name  = "fms-app"
    image = "amazon/amazon-ecs-sample" # Replace with your ECR image
    portMappings = [{
      containerPort = 80
      hostPort      = 80
    }]
  }])
}

# Lambda for real-time telemetry processing (Task 3)
resource "aws_lambda_function" "telemetry_processor" {
  filename      = "lambda_function_payload.zip" # Ensure you have a placeholder zip
  function_name = "tmg-telemetry-processor"
  role          = aws_iam_role.ecs_task_execution_role.arn
  handler       = "index.handler"
  runtime       = "python3.9"

  vpc_config {
    subnet_ids         = module.vpc.private_subnets
    security_group_ids = [aws_security_group.alb_sg.id]
  }
}

# Aurora MySQL Cluster (Multi-AZ)
resource "aws_rds_cluster" "tmg_aurora" {
  cluster_identifier      = "tmg-aurora-cluster"
  engine                  = "aurora-mysql"
  engine_version          = "5.7.mysql_aurora.2.11.2"
  availability_zones      = ["us-east-1a", "us-east-1b"]
  database_name           = "tmgdb"
  master_username         = "admin"
  master_password         = "ChangeMe123!" # Use Secrets Manager in real production
  backup_retention_period = 5
  preferred_backup_window = "07:00-09:00"
  db_subnet_group_name    = module.vpc.database_subnet_group_name
  storage_encrypted       = true
  kms_key_id              = aws_kms_key.tmg_key.arn
  skip_final_snapshot     = true
}

# DynamoDB for Real-time IoT Telemetry
resource "aws_dynamodb_table" "telemetry_data" {
  name           = "TMG_Vehicle_Telemetry"
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "VehicleID"
  range_key      = "Timestamp"

  attribute {
    name = "VehicleID"
    type = "S"
  }

  attribute {
    name = "Timestamp"
    type = "N"
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = aws_kms_key.tmg_key.arn
  }
}

# S3 Bucket for Analytics Data (Task 3)
resource "aws_s3_bucket" "analytics_storage" {
  bucket = "tmg-analytics-data-lake-${random_id.suffix.hex}"
}

resource "random_id" "suffix" {
  byte_length = 4
}

# SQS for Event-Driven Architecture
resource "aws_sqs_queue" "iot_queue" {
  name                      = "tmg-iot-telemetry-queue"
  kms_master_key_id         = aws_kms_key.tmg_key.id
  receive_wait_time_seconds = 20
}

# SNS Topic for Predictive Maintenance Alerts
resource "aws_sns_topic" "maintenance_alerts" {
  name              = "tmg-maintenance-alerts"
  kms_master_key_id = aws_kms_key.tmg_key.id
}