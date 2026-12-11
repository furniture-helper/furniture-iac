variable "project" {
  description = "Project name prefix for resources"
  type        = string
}

variable "ecr_repo_url" {
  description = "ECR repository URL for the Auth API container image"
  type        = string
}

variable "image_tag" {
  description = "Immutable image tag to deploy"
  type        = string
}

variable "rds_db_endpoint" {
  description = "Endpoint of the RDS instance"
  type        = string
}

variable "rds_db_name" {
  description = "Name of the existing RDS database"
  type        = string
}

variable "auth_api_db_username" {
  description = "Database username used by the Auth API"
  type        = string
}

variable "rds_db_resource_id" {
  description = "Resource ID of the RDS DB instance for IAM authentication"
  type        = string
}

variable "shared_services_region" {
  description = "AWS region containing the RDS instance"
  type        = string
}

variable "frontend_url" {
  description = "Frontend origin trusted by the Auth API"
  type        = string
}

variable "search_frontend_urls" {
  description = "Search frontend origins trusted by the Auth API"
  type        = list(string)
}

variable "auth_api_domain_name" {
  description = "Custom domain name for the Auth API"
  type        = string
}
