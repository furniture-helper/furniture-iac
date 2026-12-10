variable "project" {
  description = "The name of the project for tagging resources"
  type        = string
}

variable "search_api_lambda_invoke_arn" {
  description = "The ARN of the Lambda function to invoke"
  type        = string
}

variable "search_api_lambda_function_name" {
  description = "The name of the Lambda function to invoke"
  type        = string
}

variable "search_frontend_origins" {
  description = "Allowed origins for CORS configuration"
  type        = list(string)
}

resource "aws_apigatewayv2_api" "http_api" {
  name          = "search-api-http-api"
  protocol_type = "HTTP"

  tags = {
    Project = var.project
    Name    = "search-api-http-api"
  }

  cors_configuration {
    allow_origins = flatten([
      for origin in var.search_frontend_origins : [
        "https://${origin}",
        "https://www.${origin}"
      ]
    ])
    allow_methods = ["POST", "GET", "OPTIONS"]
    allow_headers = ["content-type", "authorization"]
    max_age       = 300
  }
}

resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id                 = aws_apigatewayv2_api.http_api.id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = var.search_api_lambda_invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "search_products_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/search"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "search_grouped_products_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/search-grouped"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_products_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_price_history_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/price-history"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_similar_products_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/similar"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "mark_matching_products_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "POST /products/mark-matching"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_random_product_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/random"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_product_metadata_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/metadata"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_metadata_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /metadata"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_source_crawled_page_url_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/source-crawled-page"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}

resource "aws_apigatewayv2_route" "get_source_minimized_page_url_route" {
  # checkov:skip=CKV_AWS_309: "No auth is required for this route"
  api_id             = aws_apigatewayv2_api.http_api.id
  route_key          = "GET /products/source-minimized-page"
  target             = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
  authorization_type = "NONE"
}


resource "aws_apigatewayv2_stage" "default_stage" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true

  default_route_settings {
    detailed_metrics_enabled = true

    throttling_burst_limit = 100
    throttling_rate_limit  = 1
  }

  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.search_api_gateway_logs.arn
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
    Name    = "search-api-default-stage"
  }
}

resource "aws_lambda_permission" "api_gw_permission" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.search_api_lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}

output "search_api_endpoint" {
  value = aws_apigatewayv2_stage.default_stage.invoke_url
}

output "search_api_id" {
  value = aws_apigatewayv2_api.http_api.id
}

output "search_api_stage_name" {
  value = aws_apigatewayv2_stage.default_stage.name
}
