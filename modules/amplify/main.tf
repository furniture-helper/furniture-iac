variable "project" {
  description = "Project name for tagging"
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

module "auth_app" {
  source                   = "./auth_app"
  project                  = var.project
  auth_api_base_url        = var.auth_api_base_url
  search_v2_site_url       = var.search_v2_site_url
  auth_app_domain_name     = var.auth_app_domain_name
  wherecanibuythis_zone_id = var.wherecanibuythis_zone_id
}

output "auth_app_endpoint" {
  description = "URL of the Auth frontend on its custom domain"
  value       = module.auth_app.auth_app_endpoint
}
