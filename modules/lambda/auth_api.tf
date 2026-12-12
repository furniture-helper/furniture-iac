variable "auth_api_ecr_repo_url" {
  description = "ECR repository URL for the Auth API image"
  type        = string
}

variable "auth_api_db_username" {
  description = "Database username used by the Auth API workload"
  type        = string
}

variable "auth_api_db_name" {
  description = "Existing RDS database name containing the auth schema"
  type        = string
}

variable "auth_api_db_resource_id" {
  description = "Resource ID of the RDS DB instance for IAM authentication"
  type        = string
}

variable "auth_api_rds_db_endpoint" {
  description = "Endpoint of the RDS instance used by the Auth API"
  type        = string
}

variable "auth_api_shared_services_region" {
  description = "AWS region containing the RDS instance"
  type        = string
}

variable "auth_api_frontend_url" {
  description = "Frontend origin trusted by the Auth API"
  type        = string
}

variable "auth_api_search_frontend_urls" {
  description = "Search frontend origins trusted by the Auth API"
  type        = list(string)
}

variable "auth_api_domain_name" {
  description = "Custom domain name for the Auth API"
  type        = string
}

module "auth_api" {
  source = "./auth_api"

  project                = var.project
  ecr_repo_url           = var.auth_api_ecr_repo_url
  image_tag              = "93ac9f1b5c19ada333a7b443f976e593b8ca5af9"
  rds_db_endpoint        = var.auth_api_rds_db_endpoint
  rds_db_name            = var.auth_api_db_name
  auth_api_db_username   = var.auth_api_db_username
  rds_db_resource_id     = var.auth_api_db_resource_id
  shared_services_region = var.auth_api_shared_services_region
  frontend_url           = var.auth_api_frontend_url
  search_frontend_urls   = var.auth_api_search_frontend_urls
  auth_api_domain_name   = var.auth_api_domain_name
}

output "auth_api_lambda_invoke_arn" {
  value = module.auth_api.lambda_invoke_arn
}

output "auth_api_lambda_function_name" {
  value = module.auth_api.lambda_function_name
}
