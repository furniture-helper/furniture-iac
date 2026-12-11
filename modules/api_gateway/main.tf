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

locals {
  search_api_public_routes = {
    "/products/search"                = ["get"]
    "/products/search-grouped"        = ["get"]
    "/products/all"                   = ["get"]
    "/products"                       = ["get"]
    "/products/price-history"         = ["get"]
    "/products/similar"               = ["get"]
    "/products/random"                = ["get"]
    "/products/metadata"              = ["get"]
    "/metadata"                       = ["get"]
    "/products/source-crawled-page"   = ["get"]
    "/products/source-minimized-page" = ["get"]
  }

  search_api_authenticated_routes = {
    "/products/mark-matching" = ["post"]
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
  name        = "search-api-rest-api"
  description = "REST API Gateway for the Search API"
  body        = jsonencode(local.search_api_openapi_document)

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  put_rest_api_mode = "overwrite"

  tags = {
    Project = var.project
    Name    = "search-api-rest-api"
  }
}

resource "aws_api_gateway_deployment" "search_api" {
  rest_api_id = aws_api_gateway_rest_api.search_api.id

  triggers = {
    redeployment = sha1(aws_api_gateway_rest_api.search_api.body)
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_api_gateway_stage" "search_api" {
  rest_api_id   = aws_api_gateway_rest_api.search_api.id
  deployment_id = aws_api_gateway_deployment.search_api.id
  stage_name    = "prod"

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
  rest_api_id = aws_api_gateway_rest_api.search_api.id
  stage_name  = aws_api_gateway_stage.search_api.stage_name
  method_path = "*/*"

  settings {
    metrics_enabled        = true
    throttling_burst_limit = 100
    throttling_rate_limit  = 1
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
