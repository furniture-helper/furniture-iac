resource "aws_cloudwatch_log_group" "auth_amplify_log_group" {
  # checkov:skip=CKV_AWS_158: "Will add KMS encryption later"
  # checkov:skip=CKV_AWS_338: "I cannot afford to keep logs for 1 year"
  name              = "/aws/amplify/${aws_amplify_app.furniture_auth_app.id}"
  retention_in_days = 14

  tags = {
    Project = var.project
    Name    = "auth_amplify_log_group"
  }
}
