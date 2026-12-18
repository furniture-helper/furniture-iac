variable "furniture_cluster_arn" {
  description = "ARN of the ECS cluster where the lightweight crawler task will run"
  type        = string
}

variable "security_group_ids" {
  description = "Security group IDs to attach to the ECS task"
  type        = list(string)
}

variable "subnet_ids" {
  description = "Subnet IDs where the ECS task will run"
  type        = list(string)
}

resource "aws_iam_role" "events_invoke_ecs_role" {
  name = "${var.project}-lightweight-crawler-v2-events-invoke-ecs-${data.aws_region.current.region}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "events.amazonaws.com" }
        Action    = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-lightweight-crawler-v2-events-invoke-ecs-role-${data.aws_region.current.region}"
  }
}

resource "aws_iam_role_policy" "events_invoke_ecs_policy" {
  role = aws_iam_role.events_invoke_ecs_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowRunTask"
        Effect = "Allow"
        Action = [
          "ecs:RunTask"
        ]
        Resource = [
          aws_ecs_task_definition.lightweight_crawler_v2_task_definition.arn
        ]
        Condition = {
          StringEquals = {
            "ecs:cluster" = var.furniture_cluster_arn
          }
        }
      },
      {
        Sid    = "AllowPassRole"
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        Resource = [
          var.task_execution_role_arn,
          aws_iam_role.lightweight_crawler_v2_task_role.arn
        ]
      },
      {
        Sid    = "AllowTaggingTasks"
        Effect = "Allow"
        Action = [
          "ecs:TagResource"
        ]
        Resource = [
          "arn:aws:ecs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:task/*"
        ]
      }
    ]
  })
}

resource "aws_cloudwatch_event_rule" "lightweight_crawler_v2_event_rule" {
  name                = "${var.project}-lightweight-crawler-v2-event-rule"
  description         = "Run lightweight crawler v2 daily at 20:00 UTC"
  schedule_expression = "cron(0 20 * * ? *)"
  tags = {
    Project = var.project
    Name    = "${var.project}-lightweight-crawler-v2-event-rule"
  }

  state = "ENABLED"
}

resource "aws_cloudwatch_event_target" "lightweight_crawler_v2_ecs_target" {
  rule      = aws_cloudwatch_event_rule.lightweight_crawler_v2_event_rule.name
  arn       = var.furniture_cluster_arn
  role_arn  = aws_iam_role.events_invoke_ecs_role.arn
  target_id = "${var.project}-lightweight-crawler-v2-ecs-target"

  ecs_target {
    task_definition_arn = aws_ecs_task_definition.lightweight_crawler_v2_task_definition.arn
    task_count          = 1

    capacity_provider_strategy {
      capacity_provider = "FARGATE_SPOT"
      weight            = 1
    }

    network_configuration {
      subnets          = var.subnet_ids
      security_groups  = var.security_group_ids
      assign_public_ip = true
    }

    tags = {
      Name    = "${var.project}-lightweight-crawler-v2-task-scheduled"
      Project = var.project
    }
  }
}
