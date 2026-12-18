variable "project" {
  description = "Project name"
  type        = string
}

variable "ecr_repo_url" {
  description = "ECR repository URL for the lightweight crawler v2 container image"
  type        = string
}

variable "image_tag" {
  description = "Image tag for the lightweight crawler v2 container"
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

variable "lightweight_crawler_db_username" {
  description = "Database username used by the lightweight crawler"
  type        = string
}

variable "furniture_db_name" {
  description = "Name of the furniture database"
  type        = string
}

variable "kafka_public_ip" {
  description = "Public IP address of the Kafka broker"
  type        = string
}

data "aws_region" "current" {}

locals {
  container = {
    name      = "lightweight_crawler_v2"
    image     = "${var.ecr_repo_url}:${var.image_tag}"
    cpu       = 1024
    memory    = 8192
    essential = true

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = "/aws/ecs/lightweight_crawler_v2"
        "awslogs-region"        = data.aws_region.current.region
        "awslogs-stream-prefix" = "ecs"
      }
    }

    environment = [
      { name = "CLASSIFICATION_EVENTS_TOPIC", value = "classification-events" },
      { name = "CRAWLER_EVENTS_TOPIC", value = "crawler-events" },
      { name = "DOMAIN_SOURCE", value = "postgres" },
      { name = "EXTRACTION_EVENTS_TOPIC", value = "extraction-events" },
      { name = "KAFKA_BROKER", value = "${var.kafka_public_ip}:9092" },
      { name = "LOG_LEVEL", value = "INFO" },
      { name = "MAX_CONCURRENCY", value = "5" },
      { name = "PG_DATABASE", value = var.furniture_db_name },
      { name = "PG_HOST", value = var.rds_db_endpoint },
      { name = "PG_PORT", value = "5432" },
      { name = "PG_SCHEMA", value = "public" },
      { name = "RDS_IAM_USER", value = var.lightweight_crawler_db_username }
    ]
  }

  container_definitions = [local.container]
}

resource "aws_ecs_task_definition" "lightweight_crawler_v2_task_definition" {
  family                   = "lightweight_crawler_v2"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = 1024
  memory                   = 8192

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  execution_role_arn = var.task_execution_role_arn
  task_role_arn      = aws_iam_role.lightweight_crawler_v2_task_role.arn

  container_definitions = jsonencode(local.container_definitions)

  tags = {
    Project = var.project
    Name    = "lightweight-crawler-v2-task-definition"
  }
}

output "lightweight_crawler_v2_task_definition_arn" {
  value       = aws_ecs_task_definition.lightweight_crawler_v2_task_definition.arn
  description = "ARN of the ECS task definition for the lightweight crawler v2 container"
}
