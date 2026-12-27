resource "aws_sqs_queue" "notifications_queue" {
  # checkov:skip=CKV_AWS_27: "Encryption not required for this use case"
  name                       = "${var.project}-notifications-queue"
  delay_seconds              = 0
  max_message_size           = 10240
  message_retention_seconds  = 86400
  receive_wait_time_seconds  = 10
  visibility_timeout_seconds = 3600

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.notifications_dlq.arn
    maxReceiveCount     = 3
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-notifications-queue"
  }
}

resource "aws_sqs_queue" "notifications_dlq" {
  # checkov:skip=CKV_AWS_27: "Encryption not required for this use case"
  name                       = "${var.project}-notifications-dlq"
  delay_seconds              = 0
  max_message_size           = 2048
  message_retention_seconds  = 86400
  receive_wait_time_seconds  = 10
  visibility_timeout_seconds = 3600

  tags = {
    Project = var.project
    Name    = "${var.project}-notifications-dlq"
  }
}

output "notifications_queue_arn" {
  description = "ARN of the notifications SQS queue"
  value       = aws_sqs_queue.notifications_queue.arn
}

output "notifications_queue_url" {
  description = "URL of the notifications SQS queue"
  value       = aws_sqs_queue.notifications_queue.url
}

output "notifications_dlq_arn" {
  description = "ARN of the notifications dead-letter queue"
  value       = aws_sqs_queue.notifications_dlq.arn
}

output "notifications_dlq_url" {
  description = "URL of the notifications dead-letter queue"
  value       = aws_sqs_queue.notifications_dlq.url
}
