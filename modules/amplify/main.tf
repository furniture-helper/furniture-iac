variable "project" {
  description = "Project name for tagging"
  type        = string
}

variable "database_credentials_secret_arn" {
  description = "ARN of the Secrets Manager secret containing the database credentials"
  type        = string
}

variable "database_credentials_secret_name" {
  description = "Name of the Secrets Manager secret containing the database credentials"
  type        = string
}

variable "db_endpoint" {
  description = "Endpoint of the RDS database"
  type        = string
}

variable "s3_raw_html_bucket_name" {
  description = "Name of the S3 bucket for the furniture crawler"
  type        = string
}

variable "s3_minimized_html_bucket_name" {
  description = "Name of the S3 bucket for the minimized HTML files"
  type        = string
}

variable "search_api_base_url" {
  description = "The base URL of the search API"
  type        = string
}

variable "search_v2_api_base_url" {
  description = "The base URL of the Search V2 API"
  type        = string
}

variable "search_v2_site_url" {
  description = "The URL of the Search V2 site"
  type        = string
}

variable "auth_api_base_url" {
  description = "The base URL of the Auth API"
  type        = string
}

variable "auth_app_domain_name" {
  description = "Custom domain name for the Auth frontend"
  type        = string
}

variable "wherecanibuythis_zone_id" {
  description = "Route 53 hosted zone ID for the Search V2 domain"
  type        = string
}

variable "search_v2_legacy_domain_name" {
  description = "Legacy Search V2 app domain name"
  type        = string
}

variable "search_v2_domain_name" {
  description = "Search V2 app domain name"
  type        = string
}

variable "search_app_domain_name" {
  description = "Legacy Search app domain name"
  type        = string
}

variable "furniture_domain_name" {
  description = "Legacy hosted zone domain name"
  type        = string
}


module "labeller_app" {
  source                           = "./labeller_app"
  project                          = var.project
  database_credentials_secret_arn  = var.database_credentials_secret_arn
  database_credentials_secret_name = var.database_credentials_secret_name
  db_endpoint                      = var.db_endpoint
  s3_raw_html_bucket_name          = var.s3_raw_html_bucket_name
  s3_minimized_html_bucket_name    = var.s3_minimized_html_bucket_name
  furniture_domain_name            = var.furniture_domain_name
}

module "search_app" {
  source                 = "./search_app"
  project                = var.project
  search_api_base_url    = var.search_api_base_url
  search_app_domain_name = var.search_app_domain_name
}

module "search_v2_app" {
  source                       = "./search_v2_app"
  project                      = var.project
  search_api_base_url          = var.search_v2_api_base_url
  site_url                     = var.search_v2_site_url
  auth_api_base_url            = var.auth_api_base_url
  auth_app_domain_name         = var.auth_app_domain_name
  wherecanibuythis_zone_id     = var.wherecanibuythis_zone_id
  search_v2_legacy_domain_name = var.search_v2_legacy_domain_name
  search_v2_domain_name        = var.search_v2_domain_name
}

module "auth_app" {
  source                   = "./auth_app"
  project                  = var.project
  auth_api_base_url        = var.auth_api_base_url
  search_v2_site_url       = var.search_v2_site_url
  auth_app_domain_name     = var.auth_app_domain_name
  wherecanibuythis_zone_id = var.wherecanibuythis_zone_id
}

output "search_app_endpoint" {
  description = "URL of the Amplify app hosting the furniture search frontend"
  value       = module.search_app.search_app_endpoint
}

output "search_v2_app_endpoint" {
  description = "URL of the Amplify app hosting the furniture search v2 frontend"
  value       = module.search_v2_app.search_v2_app_endpoint
}

output "search_v2_custom_domain_endpoint" {
  description = "URL of Search V2 on its custom domain"
  value       = module.search_v2_app.wherecanibuythis_app_endpoint
}

output "auth_app_endpoint" {
  description = "URL of the Auth frontend on its custom domain"
  value       = module.auth_app.auth_app_endpoint
}
