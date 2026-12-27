variable "auth_api_lambda_invoke_arn" {
  description = "Invoke ARN of the Auth API Lambda"
  type        = string
  default     = ""
}

variable "auth_api_lambda_function_name" {
  description = "Name of the Auth API Lambda"
  type        = string
  default     = ""
}

data "aws_region" "current" {}

resource "aws_iam_role" "auth_api_gateway_cloudwatch" {
  name = "${var.project}-auth-api-gateway-cloudwatch-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRole"
      Principal = {
        Service = "apigateway.amazonaws.com"
      }
    }]
  })

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-gateway-cloudwatch-role"
  }
}

resource "aws_iam_role_policy_attachment" "auth_api_gateway_cloudwatch" {
  role       = aws_iam_role.auth_api_gateway_cloudwatch.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonAPIGatewayPushToCloudWatchLogs"
}

resource "aws_api_gateway_account" "auth_api" {
  cloudwatch_role_arn = aws_iam_role.auth_api_gateway_cloudwatch.arn

  depends_on = [aws_iam_role_policy_attachment.auth_api_gateway_cloudwatch]
}

resource "aws_api_gateway_rest_api" "auth_api" {
  name        = "${var.project}-auth-api"
  description = "REST API Gateway for the furniture Auth API"

  lifecycle {
    create_before_destroy = true
  }

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api"
  }
}

resource "aws_api_gateway_resource" "auth_api_proxy" {
  rest_api_id = aws_api_gateway_rest_api.auth_api.id
  parent_id   = aws_api_gateway_rest_api.auth_api.root_resource_id
  path_part   = "{proxy+}"
}

resource "aws_api_gateway_method" "auth_api_proxy" {
  # checkov:skip=CKV_AWS_59: "Application-level authentication protects routes; OAuth endpoints are public"
  # checkov:skip=CKV2_AWS_53: "Lambda proxy passes request validation to the Auth application"
  rest_api_id   = aws_api_gateway_rest_api.auth_api.id
  resource_id   = aws_api_gateway_resource.auth_api_proxy.id
  http_method   = "ANY"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "auth_api_proxy" {
  rest_api_id             = aws_api_gateway_rest_api.auth_api.id
  resource_id             = aws_api_gateway_resource.auth_api_proxy.id
  http_method             = aws_api_gateway_method.auth_api_proxy.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.auth_api_lambda_invoke_arn
}

resource "aws_api_gateway_method" "auth_api_root" {
  # checkov:skip=CKV_AWS_59: "Application-level authentication protects routes; OAuth endpoints are public"
  # checkov:skip=CKV2_AWS_53: "Lambda proxy passes request validation to the Auth application"
  rest_api_id   = aws_api_gateway_rest_api.auth_api.id
  resource_id   = aws_api_gateway_rest_api.auth_api.root_resource_id
  http_method   = "ANY"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "auth_api_root" {
  rest_api_id             = aws_api_gateway_rest_api.auth_api.id
  resource_id             = aws_api_gateway_rest_api.auth_api.root_resource_id
  http_method             = aws_api_gateway_method.auth_api_root.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = var.auth_api_lambda_invoke_arn
}

resource "aws_cloudwatch_log_group" "auth_api_gateway_logs" {
  # checkov:skip=CKV_AWS_158: "Will add KMS encryption later"
  # checkov:skip=CKV_AWS_338: "I cannot afford to keep logs for 1 year"
  name              = "/aws/api_gateway/${aws_api_gateway_rest_api.auth_api.id}"
  retention_in_days = 14

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-gateway-logs"
  }
}

resource "aws_api_gateway_deployment" "auth_api" {
  rest_api_id = aws_api_gateway_rest_api.auth_api.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.auth_api_proxy,
      aws_api_gateway_method.auth_api_proxy,
      aws_api_gateway_integration.auth_api_proxy,
      aws_api_gateway_method.auth_api_root,
      aws_api_gateway_integration.auth_api_root
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_integration.auth_api_proxy,
    aws_api_gateway_integration.auth_api_root
  ]
}

resource "aws_api_gateway_stage" "auth_api" {
  # checkov:skip=CKV_AWS_120: "Auth and OAuth responses are user-specific and must not be cached"
  # checkov:skip=CKV2_AWS_29: "WAF is not part of the existing public API Gateway pattern"
  # checkov:skip=CKV2_AWS_51: "Browser-based OAuth clients cannot use API Gateway client certificates"
  #checkov:skip=CKV_AWS_73: "X-Ray tracing is intentionally disabled"
  #checkov:skip=CKV2_AWS_4: "Logging level is configured via method settings; stage access logs remain enabled"
  rest_api_id          = aws_api_gateway_rest_api.auth_api.id
  deployment_id        = aws_api_gateway_deployment.auth_api.id
  stage_name           = "prod"
  xray_tracing_enabled = false

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.auth_api_gateway_logs.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      caller         = "$context.identity.caller"
      user           = "$context.identity.user"
      requestTime    = "$context.requestTime"
      httpMethod     = "$context.httpMethod"
      resourcePath   = "$context.resourcePath"
      status         = "$context.status"
      protocol       = "$context.protocol"
      responseLength = "$context.responseLength"
    })
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-stage"
  }

  depends_on = [aws_api_gateway_account.auth_api]
}

resource "aws_api_gateway_method_settings" "auth_api" {
  # checkov:skip=CKV_AWS_225: "Auth and OAuth responses are user-specific and must not be cached"
  rest_api_id = aws_api_gateway_rest_api.auth_api.id
  stage_name  = aws_api_gateway_stage.auth_api.stage_name
  method_path = "*/*"

  settings {
    metrics_enabled        = false
    logging_level          = "INFO"
    data_trace_enabled     = false
    throttling_burst_limit = 100
    throttling_rate_limit  = 1
  }
}

resource "aws_lambda_permission" "auth_api_gateway" {
  statement_id  = "AllowExecutionFromAuthAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.auth_api_lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.auth_api.execution_arn}/*/*/*"
}

output "auth_api_rest_api_id" {
  value = aws_api_gateway_rest_api.auth_api.id
}

output "auth_api_stage_name" {
  value = aws_api_gateway_stage.auth_api.stage_name
}

output "auth_api_endpoint" {
  value = "https://${aws_api_gateway_rest_api.auth_api.id}.execute-api.${data.aws_region.current.region}.amazonaws.com/${aws_api_gateway_stage.auth_api.stage_name}"
}
