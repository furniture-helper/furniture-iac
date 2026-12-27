locals {
  digest_generator_schedules = {
    daily = {
      schedule_expression = "cron(0 11 * * ? *)"
      frequency           = "daily"
      time                = "11:00 UTC"
    }
    weekly = {
      schedule_expression = "cron(0 12 ? * MON *)"
      frequency           = "weekly"
      time                = "12:00 UTC"
    }
    monthly = {
      schedule_expression = "cron(0 13 1 * ? *)"
      frequency           = "monthly"
      time                = "13:00 UTC"
    }
  }
}

resource "aws_cloudwatch_event_rule" "digest_generator" {
  for_each = local.digest_generator_schedules

  name                = "${var.project}-digest-generator-${each.key}"
  description         = "Run digest generator ${each.value.frequency} at ${each.value.time}"
  schedule_expression = each.value.schedule_expression
  state               = "ENABLED"

  tags = {
    Project = var.project
    Name    = "${var.project}-digest-generator-${each.key}"
  }
}

resource "aws_cloudwatch_event_target" "digest_generator" {
  for_each = local.digest_generator_schedules

  rule      = aws_cloudwatch_event_rule.digest_generator[each.key].name
  arn       = var.ecs_cluster_arn
  role_arn  = aws_iam_role.digest_generator_events_invoke_ecs.arn
  target_id = "${var.project}-digest-generator-${each.key}-ecs-target"
  input = jsonencode({
    containerOverrides = [
      {
        name = local.digest_generator_container_name
        environment = [
          {
            name  = "DIGEST_FREQUENCY"
            value = each.value.frequency
          }
        ]
      }
    ]
  })

  ecs_target {
    task_definition_arn = aws_ecs_task_definition.digest_generator.arn
    task_count          = 1
    launch_type         = "EC2"

    tags = {
      Project = var.project
      Name    = "${var.project}-digest-generator-${each.key}-scheduled"
    }
  }
}
