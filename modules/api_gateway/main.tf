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

variable "auth_api_domain_name" {
  description = "The custom domain name of the Auth API JWT issuer"
  type        = string
}

variable "search_api_error_origin" {
  description = "Allowed origin for gateway-generated Search API error responses"
  type        = string
}

locals {
  search_api_public_routes = {
    "/products/search"         = ["get"]
    "/products/search-grouped" = ["get"]
    "/products/all"            = ["get"]
    "/products"                = ["get"]
    "/products/price-history"  = ["get"]
    "/products/similar"        = ["get"]
    "/products/random"         = ["get"]
    "/metadata"                = ["get"]
    "/price-drops/absolute"    = ["get"]
    "/price-drops/relative"    = ["get"]
    "/products/metadata"       = ["get"]

  }

  search_api_authenticated_routes = {
    "/products/mark-matching"           = ["post"]
    "/products/mark-similarity"         = ["post"]
    "/products/source-crawled-page"     = ["get"]
    "/products/source-minimized-page"   = ["get"]
    "/correct"                          = ["post"]
    "/favourites"                       = ["get", "post", "delete"]
    "/notifications/digest/preferences" = ["get", "post"]
  }

  search_api_gateway_response_types = toset([
    "UNAUTHORIZED",
    "ACCESS_DENIED",
    "THROTTLED",
    "QUOTA_EXCEEDED",
    "DEFAULT_4XX",
    "DEFAULT_5XX"
  ])

  search_api_gateway_response_status_codes = {
    ACCESS_DENIED  = "403"
    THROTTLED      = "429"
    QUOTA_EXCEEDED = "429"
    UNAUTHORIZED   = "401"
  }

  search_api_gateway_response_parameters = {
    "gatewayresponse.header.Access-Control-Allow-Origin"  = "'${var.search_api_error_origin}'"
    "gatewayresponse.header.Access-Control-Allow-Headers" = "'Content-Type,Authorization'"
    "gatewayresponse.header.Access-Control-Allow-Methods" = "'GET,POST,DELETE,OPTIONS'"
  }

  search_api_lambda_operation = {
    responses = {
      "200" = {
        description = "Lambda proxy response"
      }
    }
    "x-amazon-apigateway-integration" = {
      type       = "aws_proxy"
      httpMethod = "POST"
      uri        = var.search_api_lambda_invoke_arn
    }
  }

  search_api_public_openapi_paths = {
    for path, methods in local.search_api_public_routes : path => merge(
      {
        for method in methods : method => local.search_api_lambda_operation
      },
      {
        options = local.search_api_lambda_operation
      }
    )
  }

  search_api_authenticated_openapi_paths = {
    for path, methods in local.search_api_authenticated_routes : path => merge(
      {
        for method in methods : method => merge(
          local.search_api_lambda_operation,
          {
            security = [
              {
                search_api_jwt = []
              }
            ]
          }
        )
      },
      {
        options = local.search_api_lambda_operation
      }
    )
  }

  search_api_openapi_document = {
    openapi = "3.0.1"
    info = {
      title   = "Search API"
      version = "1.0"
    }
    paths = merge(
      local.search_api_public_openapi_paths,
      local.search_api_authenticated_openapi_paths
    )
    components = {
      securitySchemes = {
        search_api_jwt = {
          type                           = "apiKey"
          name                           = "Authorization"
          in                             = "header"
          "x-amazon-apigateway-authtype" = "jwt"
          "x-amazon-apigateway-authorizer" = {
            type = "jwt"
            jwtConfiguration = {
              issuers = [
                {
                  issuer    = "https://${var.auth_api_domain_name}"
                  audiences = ["access"]
                }
              ]
              defaultAlgorithms = ["ES256"]
            }
          }
        }
      }
    }
  }
}

resource "aws_api_gateway_rest_api" "search_api" {
  #checkov:skip=CKV_AWS_120: "Cannot afford caching right now - NextJS already handles some of it"
  name        = "search-api-rest-api"
  description = "REST API Gateway for the Search API"
  body        = jsonencode(local.search_api_openapi_document)

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  put_rest_api_mode = "overwrite"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Project = var.project
    Name    = "search-api-rest-api"
  }
}

resource "aws_api_gateway_gateway_response" "search_api_cors" {
  for_each = local.search_api_gateway_response_types

  rest_api_id         = aws_api_gateway_rest_api.search_api.id
  response_type       = each.value
  response_parameters = local.search_api_gateway_response_parameters
  response_templates = {
    "application/json" = "{\"message\":$context.error.messageString}"
  }
  status_code = lookup(local.search_api_gateway_response_status_codes, each.value, null)
}

resource "aws_api_gateway_deployment" "search_api" {
  rest_api_id = aws_api_gateway_rest_api.search_api.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_rest_api.search_api.body,
      local.search_api_gateway_response_types,
      local.search_api_gateway_response_parameters
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [aws_api_gateway_gateway_response.search_api_cors]
}

resource "aws_api_gateway_stage" "search_api" {
  #checkov:skip=CKV2_AWS_29: "WAF to be added later"
  #checkov:skip=CKV_AWS_120: "Cannot afford caching right now - NextJS already handles some of it"
  #checkov:skip=CKV2_AWS_51: "Client certificates not necessary for Lambda proxy integration"
  #checkov:skip=CKV_AWS_73: "X-Ray tracing is intentionally disabled"
  #checkov:skip=CKV2_AWS_4: "Logging level is configured via method settings; stage access logs remain enabled"
  rest_api_id          = aws_api_gateway_rest_api.search_api.id
  deployment_id        = aws_api_gateway_deployment.search_api.id
  stage_name           = "prod"
  xray_tracing_enabled = false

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
    Name    = "search-api-stage"
  }

  depends_on = [aws_api_gateway_account.auth_api]
}

resource "aws_api_gateway_method_settings" "search_api" {
  #checkov:skip=CKV_AWS_225: "Cannot afford caching right now - NextJS already handles some of it"
  #checkov:skip=CKV2_AWS_51: "Client certificates not necessary for Lambda proxy integration"
  rest_api_id = aws_api_gateway_rest_api.search_api.id
  stage_name  = aws_api_gateway_stage.search_api.stage_name
  method_path = "*/*"

  settings {
    logging_level          = "INFO"
    metrics_enabled        = false
    throttling_burst_limit = 5000
    throttling_rate_limit  = 500
  }
}

resource "aws_lambda_permission" "api_gw_permission" {
  statement_id  = "AllowExecutionFromSearchRESTAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.search_api_lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.search_api.execution_arn}/*/*/*"
}

output "search_api_endpoint" {
  value = "https://${aws_api_gateway_rest_api.search_api.id}.execute-api.${data.aws_region.current.region}.amazonaws.com/${aws_api_gateway_stage.search_api.stage_name}"
}

output "search_api_id" {
  value = aws_api_gateway_rest_api.search_api.id
}

output "search_api_stage_name" {
  value = aws_api_gateway_stage.search_api.stage_name
}
