variable "ecr_repo_urls" {
  description = "Map of AWS regions to their localized ECR repository URLs"
  type        = map(string)
}

variable "image_tag" {
  description = "Image tag for the furniture crawler container"
  type        = string
}

variable "s3_bucket_name" {
  description = "Name of the S3 bucket for the furniture crawler"
  type        = string
}

variable "task_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  type        = string
}

variable "rds_db_endpoint" {
  description = "Endpoint of the RDS database"
  type        = string
}

variable "furniture_db_name" {
  description = "Name of the furniture database"
  type        = string
}

variable "shared_services_region" {
  description = "Region where shared dependencies like SQS, S3, and Secrets live"
  type        = string
}

variable "crawler_sqs_queue_url" {
  description = "URL of the SQS queue for the crawler tasks"
  type        = string
}

variable "kafka_public_ip" {
  description = "Public IP address of the Kafka broker"
  type        = string
}

variable "navigation_timeout_s" {
  description = "Timeout in seconds for navigation tasks"
  type        = number
}

data "aws_region" "current" {}

locals {
  container = {
    name      = "furniture-crawler"
    image     = "${var.ecr_repo_urls[data.aws_region.current.region]}:${var.image_tag}"
    cpu       = 1024
    memory    = 8192
    essential = true

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = "/aws/ecs/furniture-crawler"
        "awslogs-region"        = data.aws_region.current.region
        "awslogs-stream-prefix" = "ecs"
      }
    }

    environment = [
      { name = "AWS_S3_BUCKET", value = var.s3_bucket_name },
      { name = "AWS_DEFAULT_REGION", value = var.shared_services_region },
      # ECS injects AWS_REGION as the task's local region; override it so IAM auth tokens are signed for the RDS region.
      { name = "AWS_REGION", value = var.shared_services_region },
      { name = "PAGE_STORAGE", value = "AWSStorage" },
      { name = "PG_HOST", value = var.rds_db_endpoint },
      { name = "PG_PORT", value = "5432" },
      { name = "PG_DATABASE", value = var.furniture_db_name },
      { name = "MAX_CONCURRENCY", value = "8" },
      { name = "MAX_REQUESTS_PER_MINUTE", value = "50" },
      { name = "MAX_REQUESTS_PER_CRAWL", value = "500" },
      { name = "NODE_OPTIONS", value = "--max-old-space-size=8192" },
      { name = "CRAWLEE_AVAILABLE_MEMORY_RATIO", value = "0.8" },
      { name = "LOG_LEVEL", value = "info" },
      { name = "SQS_QUEUE_URL", value = var.crawler_sqs_queue_url },
      { name = "TIMEOUT_MINS", value = "60" },
      { name = "REQUEST_HANDLER_TIMEOUT_S", value = "60" },
      { name = "KAFKA_BROKER", value = "${var.kafka_public_ip}:9092" },
      { name = "CRAWLER_EVENTS_TOPIC", value = "crawler-events" },
      { name = "CLASSIFICATION_EVENTS_TOPIC", value = "classification-events" },
      { name = "EXTRACTION_EVENTS_TOPIC", value = "extraction-events" },
      { name = "RUNNING_MODE", value = "ecs" },
      { name = "NAVIGATION_TIMEOUT_S", value = tostring(var.navigation_timeout_s) },
      { name = "RDS_IAM_USER", value = var.crawler_db_username }
    ]
  }

  container_definitions = [local.container]
}

resource "aws_ecs_task_definition" "furniture_crawler_task_definition" {
  family                   = "furniture_crawler"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = 1024
  memory                   = 8192

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  execution_role_arn = var.task_execution_role_arn
  task_role_arn      = aws_iam_role.furniture_crawler_task_role.arn

  container_definitions = jsonencode(local.container_definitions)

  tags = {
    Project = var.project
    Name    = "furniture_crawler_task_definition"
  }
}

output "furniture_crawler_task_definition_arn" {
  value       = aws_ecs_task_definition.furniture_crawler_task_definition.arn
  description = "ARN of the ECS task definition for the furniture crawler"
}
