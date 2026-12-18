variable "rds_db_resource_id" {
  description = "Resource ID of the RDS DB instance for IAM auth"
  type        = string
}

variable "shared_services_region" {
  description = "Region where the shared RDS services live"
  type        = string
}

resource "aws_iam_role" "lightweight_crawler_v2_task_role" {
  name = "${var.project}-lightweight-crawler-v2-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-lightweight-crawler-v2-task-role"
  }
}

resource "aws_iam_role_policy" "rds_iam_connect_policy" {
  name = "${var.project}-lightweight-crawler-v2-rds-iam-connect"
  role = aws_iam_role.lightweight_crawler_v2_task_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowRDSIAMConnectForLightweightCrawlerUser"
        Effect = "Allow"
        Action = [
          "rds-db:connect"
        ]
        Resource = "arn:aws:rds-db:${var.shared_services_region}:${data.aws_caller_identity.current.account_id}:dbuser:${var.rds_db_resource_id}/${var.lightweight_crawler_db_username}"
      }
    ]
  })
}
