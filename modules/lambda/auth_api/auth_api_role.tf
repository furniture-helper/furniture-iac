data "aws_caller_identity" "current" {}

resource "aws_iam_role" "auth_api_lambda_role" {
  name = "${var.project}-auth-api-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-lambda-role"
  }
}

resource "aws_iam_role_policy_attachment" "auth_api_attach_basic_execution" {
  role       = aws_iam_role.auth_api_lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "auth_api_attach_xray" {
  role       = aws_iam_role.auth_api_lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/AWSXRayDaemonWriteAccess"
}

resource "aws_iam_policy" "auth_api_secrets_policy" {
  name = "${var.project}-auth-api-secrets-policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = ["secretsmanager:GetSecretValue"]
      Resource = [
        local.token_secret_arn,
        local.google_oauth_secret_arn
      ]
    }]
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-secrets-policy"
  }
}

resource "aws_iam_role_policy_attachment" "auth_api_attach_secrets" {
  role       = aws_iam_role.auth_api_lambda_role.name
  policy_arn = aws_iam_policy.auth_api_secrets_policy.arn
}

resource "aws_iam_policy" "auth_api_rds_iam_connect_policy" {
  name = "${var.project}-auth-api-rds-iam-connect"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid      = "AllowRDSIAMConnectForAuthAPIUser"
      Effect   = "Allow"
      Action   = ["rds-db:connect"]
      Resource = "arn:aws:rds-db:${var.shared_services_region}:${data.aws_caller_identity.current.account_id}:dbuser:${var.rds_db_resource_id}/${var.auth_api_db_username}"
    }]
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-rds-iam-connect-policy"
  }
}

resource "aws_iam_role_policy_attachment" "auth_api_attach_rds_iam_connect" {
  role       = aws_iam_role.auth_api_lambda_role.name
  policy_arn = aws_iam_policy.auth_api_rds_iam_connect_policy.arn
}
