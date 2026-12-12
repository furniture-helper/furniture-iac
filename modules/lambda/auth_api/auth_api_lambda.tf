locals {
  google_oauth_secret_arn = "arn:aws:secretsmanager:eu-west-1:893404341642:secret:google_oauth_client_credentials-8nS2Av"
  token_secret_arn        = "arn:aws:secretsmanager:eu-west-1:893404341642:secret:auth_api_private_key-GWZl3U"
}

resource "aws_lambda_function" "auth_api_lambda_function" {
  # checkov:skip=CKV_AWS_116: "Dead letter queue is not required for synchronous API requests"
  # checkov:skip=CKV_AWS_117: "The Auth API follows the existing non-VPC Lambda deployment pattern"
  # checkov:skip=CKV_AWS_173: "Environment variables contain secret names, not secret values"
  # checkov:skip=CKV_AWS_272: "Code signing is not configured for the existing image-based Lambda pattern"
  function_name = "${var.project}-auth-api-lambda"
  role          = aws_iam_role.auth_api_lambda_role.arn
  package_type  = "Image"
  image_uri     = "${var.ecr_repo_url}:${var.image_tag}"
  architectures = ["arm64"]

  environment {
    variables = {
      APP_RUNTIME                          = "lambda"
      PG_HOST                              = var.rds_db_endpoint
      PG_PORT                              = "5432"
      PG_DATABASE                          = var.rds_db_name
      PG_SCHEMA                            = "auth"
      PG_USER                              = var.auth_api_db_username
      PG_SSLMODE                           = "require"
      DATABASE_CREDENTIALS_TYPE            = "rds_iam"
      GOOGLE_OAUTH_SECRETS_MANAGER_ENABLED = "true"
      GOOGLE_OAUTH_SECRET_ID               = local.google_oauth_secret_arn
      TOKEN_SECRET_SECRETS_MANAGER_ENABLED = "true"
      TOKEN_SECRET_SECRET_ID               = local.token_secret_arn
      GOOGLE_REDIRECT_URL                  = "https://${var.auth_api_domain_name}/oauth/google/callback"
      FRONTEND_URL                         = var.frontend_url
      OAUTH_REDIRECT_URI_ALLOWED_ORIGINS   = join(",", concat([var.frontend_url], var.search_frontend_urls))
      COOKIE_SECURE                        = "true"
      REFRESH_TOKEN_TTL                    = "720h"
      OIDC_ISSUER                          = "https://${var.auth_api_domain_name}"
    }
  }

  timeout     = 30
  memory_size = 128

  tracing_config {
    mode = "Active"
  }

  reserved_concurrent_executions = 10

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-lambda"
  }
}

output "lambda_invoke_arn" {
  value = aws_lambda_function.auth_api_lambda_function.invoke_arn
}

output "lambda_function_name" {
  value = aws_lambda_function.auth_api_lambda_function.function_name
}
