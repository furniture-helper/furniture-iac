locals {
  digest_generator_image_tag      = "6092474e0a58b93a08f96266f8c6a14d024dd49e"
  digest_generator_container_name = "digest-generator"
}

resource "aws_cloudwatch_log_group" "digest_generator" {
  # checkov:skip=CKV_AWS_338: "CloudWatch log group retention is set to 14 days, which is sufficient for this application"
  # checkov:skip=CKV_AWS_158: "KMS encryption is not required for this log group"
  name              = "/aws/ecs/digest-generator"
  retention_in_days = 14

  tags = {
    Project = var.project
    Name    = "${var.project}-digest-generator"
  }
}

resource "aws_ecs_task_definition" "digest_generator" {
  family                   = "${var.project}-digest-generator"
  requires_compatibilities = ["EC2"]
  network_mode             = "bridge"
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = aws_iam_role.task_execution.arn
  task_role_arn            = aws_iam_role.digest_generator_task.arn

  container_definitions = jsonencode([
    {
      name      = local.digest_generator_container_name
      image     = "${var.digest_generator_ecr_repository}:${local.digest_generator_image_tag}"
      cpu       = 256
      memory    = 512
      essential = true
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.digest_generator.name
          "awslogs-region"        = data.aws_region.current.region
          "awslogs-stream-prefix" = "ecs"
        }
      }
      environment = [
        { name = "PG_HOST", value = var.rds_db_endpoint },
        { name = "PG_PORT", value = "5432" },
        { name = "PG_DATABASE", value = var.furniture_db_name },
        { name = "PG_SCHEMA", value = "public" },
        { name = "RDS_IAM_USER", value = var.digest_generator_db_username },
        { name = "AWS_REGION", value = data.aws_region.current.region },
        { name = "DIGEST_FREQUENCY", value = "daily" },
        { name = "NOTIFICATIONS_QUEUE_ARN", value = var.notifications_queue_arn },
        { name = "LOG_LEVEL", value = "DEBUG" }
      ]
    }
  ])

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "ARM64"
  }

  lifecycle {
    precondition {
      condition     = local.digest_generator_image_tag != ""
      error_message = "Set local.digest_generator_image_tag in modules/search_frontend_v2/digest_generator.tf before running Terraform."
    }
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-digest-generator-task"
  }
}
