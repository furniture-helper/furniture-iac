terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.27.0"
    }
  }
}

provider "aws" {
  region = var.region
}

provider "aws" {
  alias  = "secondary"
  region = var.secondary_region
}

provider "aws" {
  alias  = "tertiary"
  region = var.tertiary_region
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

locals {
  furniture_domain_name         = "furniture.kaneel.xyz"
  search_app_domain_name        = "search.${local.furniture_domain_name}"
  search_v2_legacy_domain_name  = "search-v2.${local.furniture_domain_name}"
  search_v2_domain_name         = "wherecanibuythis.lk"
  search_v2_gen3_app_domain     = "furniture-search-v2-gen3-preview.amplify.app"
  search_api_legacy_domain_name = "api.${local.search_app_domain_name}"
  search_v2_api_domain_name     = "api.${local.search_v2_domain_name}"

  search_frontend_domains = [
    local.search_app_domain_name,
    local.search_v2_legacy_domain_name,
    local.search_v2_domain_name
  ]

  search_frontend_origins = flatten([
    for domain in local.search_frontend_domains : [
      domain,
      "www.${domain}"
    ]
  ])

  auth_api_domain_name  = "api.auth.${local.search_v2_domain_name}"
  auth_api_frontend_url = "https://auth.${local.search_v2_domain_name}"
}

module "s3" {
  source  = "./modules/s3"
  project = var.project
}

module "ecr" {
  source              = "./modules/ecr"
  project             = var.project
  replication_regions = [var.secondary_region, var.tertiary_region]
}

module "vpc" {
  source = "./modules/vpc"
  providers = {
    aws           = aws
    aws.secondary = aws.secondary
    aws.tertiary  = aws.tertiary
  }
  primary_availability_zone_1   = var.availability_zone_1
  primary_availability_zone_2   = var.availability_zone_2
  secondary_availability_zone_1 = var.secondary_availability_zone_1
  secondary_availability_zone_2 = var.secondary_availability_zone_2
  tertiary_availability_zone_1  = var.tertiary_availability_zone_1
  tertiary_availability_zone_2  = var.tertiary_availability_zone_2
}

module "ecs" {
  source = "./modules/ecs"
  providers = {
    aws           = aws
    aws.secondary = aws.secondary
    aws.tertiary  = aws.tertiary
  }
  project                               = var.project
  crawler_s3_bucket_name                = module.s3.crawler_storage_s3_bucket_name
  crawler_ecr_repo_urls                 = module.ecr.furniture_crawler_ecr_regional_uris
  crawler_s3_bucket_arn                 = module.s3.crawler_storage_s3_bucket_arn
  rds_sg_id                             = module.rds.rds_sg_id
  rds_db_resource_id                    = module.rds.db_resource_id_v3
  crawler_db_username                   = module.database.crawler_db_username
  lightweight_crawler_db_username       = module.database.lightweight_crawler_db_username
  minimizer_db_username                 = module.database.minimizer_db_username
  anchor_tree_generator_db_username     = module.database.anchor_tree_generator_db_username
  ecs_classifier_db_username            = module.database.ecs_classifier_db_username
  ecs_extractor_db_username             = module.database.ecs_extractor_db_username
  ecs_analytics_db_username             = module.database.ecs_analytics_db_username
  database_credentials_secret_arn       = module.rds.database_credentials_secret_arn
  rds_db_endpoint                       = module.rds.db_endpoint_v3
  shared_services_region                = var.region
  crawler_sqs_queue_url                 = module.sqs.crawler_queue_url
  crawler_sqs_queue_arn                 = module.sqs.crawler_queue_arn
  secondary_crawler_sqs_queue_url       = module.sqs.crawler_secondary_queue_url
  secondary_crawler_sqs_queue_arn       = module.sqs.crawler_secondary_queue_arn
  tertiary_crawler_sqs_queue_url        = module.sqs.crawler_tertiary_queue_url
  tertiary_crawler_sqs_queue_arn        = module.sqs.crawler_tertiary_queue_arn
  primary_crawler_schedule_expression   = var.primary_crawler_schedule_expression
  secondary_crawler_schedule_expression = var.secondary_crawler_schedule_expression
  tertiary_crawler_schedule_expression  = var.tertiary_crawler_schedule_expression
  anchor_tree_s3_bucket_arn             = module.sagemaker.sagemaker_storage_s3_bucket_arn
  anchor_tree_s3_bucket_name            = module.sagemaker.sagemaker_storage_s3_bucket_name
  html_minimizer_ecr_repo_url           = module.ecr.html_minimizer_ecr_repo_uri
  html_minimizer_s3_bucket_arn          = module.s3.minimized_html_storage_s3_bucket_arn
  html_minimizer_s3_bucket_name         = module.s3.minimized_html_storage_s3_bucket_name
  primary_public_subnet_ids             = module.vpc.primary_public_subnet_ids
  primary_vpc_id                        = module.vpc.primary_vpc_id
  secondary_public_subnet_ids           = module.vpc.secondary_public_subnet_ids
  secondary_vpc_id                      = module.vpc.secondary_vpc_id
  tertiary_public_subnet_ids            = module.vpc.tertiary_public_subnet_ids
  tertiary_vpc_id                       = module.vpc.tertiary_vpc_id
  kafka_public_ip                       = module.kafka.kafka_server_public_ip
  database_credentials_secret_name      = module.rds.database_credentials_secret_name
  analytics_ecr_repo_url                = module.ecr.furniture_analytics_ecr_repo_uri
  anchor_tree_generator_ecr_repo_url    = module.ecr.anchor_tree_generator_ecr_repo_uri
  page_classifier_ecr_repo_url          = module.ecr.page_classifier_ecr_repo_uri
  information_extractor_ecr_repo_url    = module.ecr.information_extractor_ecr_repo_uri
  product_embedder_ecr_repo_url         = module.ecr.product_embedder_ecr_repo_uri
  lightweight_crawler_v2_ecr_repo_url   = module.ecr.furniture_lightweight_crawler_v2_ecr_repo_uri
  ecs_embedder_db_username              = module.database.ecs_embedder_db_username
  furniture_db_name                     = module.database.furniture_db_name
}

module "github_actions" {
  source                          = "./modules/github_actions"
  project                         = var.project
  github_organization             = var.github_organization
  crawler_repo_arn                = module.ecr.furniture_crawler_ecr_repo_arn
  lightweight_crawler_v2_repo_arn = module.ecr.furniture_lightweight_crawler_v2_ecr_repo_arn
  crawler_queue_manager_repo_arn  = module.ecr.furniture_crawler_queue_manager_ecr_repo_arn
  html_minimizer_repo_arn         = module.ecr.html_minimizer_ecr_repo_arn
  search_api_repo_arn             = module.ecr.furniture_search_api_ecr_repo_arn
  auth_api_repo_arn               = module.ecr.furniture_auth_api_ecr_repo_arn
  analytics_repo_arn              = module.ecr.furniture_analytics_ecr_repo_arn
  anchor_tree_generator_repo_arn  = module.ecr.anchor_tree_generator_ecr_repo_arn
  page_classifier_repo_arn        = module.ecr.page_classifier_ecr_repo_arn
  information_extractor_repo_arn  = module.ecr.information_extractor_ecr_repo_arn
  product_embedder_repo_arn       = module.ecr.product_embedder_ecr_repo_arn
  frontend_v2_repo_arn            = module.ecr.furniture_frontend_v2_ecr_repo_arn
  sagemaker_s3_bucket_arn         = module.sagemaker.sagemaker_storage_s3_bucket_arn
}

module "rds" {
  source                   = "./modules/rds"
  project                  = var.project
  vpc_id                   = module.vpc.primary_vpc_id
  private_subnet_ids       = module.vpc.primary_private_subnet_ids
  public_subnet_ids        = module.vpc.primary_public_subnet_ids
  allow_public_connections = true
  ecs_primary_tasks_sg_id  = module.ecs.ecs_primary_tasks_sg_id
}

module "sqs" {
  source  = "./modules/sqs"
  project = var.project
}

module "lambda" {
  source                            = "./modules/lambda"
  crawler_sqs_queue_arn             = module.sqs.crawler_queue_arn
  crawler_ecr_repo_url              = module.ecr.furniture_crawler_queue_manager_ecr_repo_uri
  search_api_ecr_repo_url           = module.ecr.furniture_search_api_ecr_repo_uri
  project                           = var.project
  database_credentials_secret_arn   = module.rds.database_credentials_secret_arn
  crawler_sqs_queue_url             = module.sqs.crawler_queue_url
  search_api_db_username            = module.database.search_api_db_username
  crawler_queue_manager_db_username = module.database.crawler_queue_manager_db_username
  rds_db_resource_id                = module.rds.db_resource_id_v3
  shared_services_region            = var.region
  rds_db_endpoint                   = module.rds.db_endpoint_v3
  frontend_origins                  = local.search_frontend_origins
  crawler_storage_s3_bucket         = module.s3.crawler_storage_s3_bucket_name
  minimized_pages_s3_bucket         = module.s3.minimized_html_storage_s3_bucket_name
  s3_region                         = var.region
  auth_api_ecr_repo_url             = module.ecr.furniture_auth_api_ecr_repo_uri
  auth_api_db_username              = module.database.auth_api_db_username
  auth_api_db_name                  = module.database.furniture_db_name
  auth_api_db_resource_id           = module.rds.db_resource_id_v3
  auth_api_rds_db_endpoint          = module.rds.db_endpoint_v3
  auth_api_shared_services_region   = var.region
  auth_api_frontend_url             = local.auth_api_frontend_url
  auth_api_search_frontend_urls     = [for domain in local.search_frontend_origins : "https://${domain}"]
  auth_api_domain_name              = local.auth_api_domain_name
}

module "r53" {
  source = "./modules/r53"
  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
  project                       = var.project
  search_api_rest_api_id        = module.api_gateway.search_api_id
  search_api_stage_name         = module.api_gateway.search_api_stage_name
  auth_api_rest_api_id          = module.api_gateway.auth_api_rest_api_id
  auth_api_stage_name           = module.api_gateway.auth_api_stage_name
  auth_api_domain_name          = local.auth_api_domain_name
  kafka_server_public_ip        = module.kafka.kafka_server_public_ip
  furniture_domain_name         = local.furniture_domain_name
  search_app_domain_name        = local.search_app_domain_name
  search_api_legacy_domain_name = local.search_api_legacy_domain_name
  search_v2_api_domain_name     = local.search_v2_api_domain_name
  search_v2_domain_name         = local.search_v2_domain_name
  search_v2_legacy_domain_name  = local.search_v2_legacy_domain_name
  search_v2_gen3_app_domain     = local.search_v2_gen3_app_domain
  search_frontend_v2_origin_ip  = module.search_frontend_v2.public_ip
}

module "amplify" {
  source                           = "./modules/amplify"
  project                          = var.project
  database_credentials_secret_arn  = module.rds.database_credentials_secret_arn
  database_credentials_secret_name = module.rds.database_credentials_secret_name
  db_endpoint                      = module.rds.db_endpoint_v3
  s3_minimized_html_bucket_name    = module.s3.minimized_html_storage_s3_bucket_name
  s3_raw_html_bucket_name          = module.s3.crawler_storage_s3_bucket_name
  search_api_base_url              = module.r53.custom_domain_url
  search_v2_site_url               = module.r53.wherecanibuythis_site_url
  auth_api_base_url                = module.r53.auth_api_custom_domain_url
  auth_app_domain_name             = "auth.${local.search_v2_domain_name}"
  search_app_domain_name           = local.search_app_domain_name
  furniture_domain_name            = local.furniture_domain_name
  wherecanibuythis_zone_id         = module.r53.wherecanibuythis_lk_zone_id
}

module "search_frontend_v2" {
  source = "./modules/search_frontend_v2"

  project          = var.project
  vpc_id           = module.vpc.primary_vpc_id
  public_subnet_id = module.vpc.primary_public_subnet_ids[0]
  ecr_repository   = module.ecr.furniture_frontend_v2_ecr_repo_uri
  ecs_cluster_arn  = module.ecs.primary_ecs_cluster_arn
  ecs_cluster_name = module.ecs.primary_ecs_cluster_name
}

module "sagemaker" {
  source                   = "./modules/sagemaker"
  project                  = var.project
  database_credentials_arn = module.rds.database_credentials_secret_arn
  rds_db_endpoint          = module.rds.db_endpoint_v3
}

module "api_gateway" {
  source                          = "./modules/api_gateway"
  project                         = var.project
  search_api_lambda_invoke_arn    = module.lambda.search_api_lambda_invoke_arn
  search_api_lambda_function_name = module.lambda.search_api_lambda_name
  auth_api_domain_name            = local.auth_api_domain_name
  search_api_error_origin         = "https://${local.search_v2_domain_name}"
  auth_api_lambda_invoke_arn      = module.lambda.auth_api_lambda_invoke_arn
  auth_api_lambda_function_name   = module.lambda.auth_api_lambda_function_name
}

module "kafka" {
  source                                  = "./modules/kafka"
  project                                 = var.project
  vpc_id                                  = module.vpc.primary_vpc_id
  subnet_id                               = module.vpc.primary_public_subnet_ids[0]
  rds_db_endpoint                         = module.rds.db_endpoint_v3
  metabase_user                           = module.database.metabase_user
  metabase_user_db_credentials_secret_arn = module.database.metabase_user_db_credentials_secret_arn
}

module "database" {
  source                           = "./modules/database"
  rds_endpoint                     = module.rds.db_endpoint_v3
  db_iam_auth_token                = var.db_iam_auth_token
  database_credentials_secret_name = module.rds.database_credentials_secret_name
  project                          = var.project
}

# output "db_endpoint_v3" {
#   description = "RDS Database Endpoint v2"
#   value       = module.rds.db_endpoint_v3
# }

output "db_endpoint_v3" {
  description = "RDS Database Endpoint v3"
  value       = module.rds.db_endpoint_v3
}

output "db_instance_id_v3" {
  description = "RDS Database Instance ID v3"
  value       = module.rds.db_instance_id_v3
}

output "db_resource_id_v3" {
  description = "RDS Database Resource ID v3"
  value       = module.rds.db_resource_id_v3
}

output "furniture_kaneel_xyz_nameservers" {
  description = "Nameservers for the legacy hosted zone (copy these to the registrar)"
  value       = module.r53.namecheap_nameservers
}

output "wherecanibuythis_lk_nameservers" {
  description = "Nameservers for the Search V2 domain (configure these at the registrar)"
  value       = module.r53.wherecanibuythis_lk_nameservers
}

output "rds_token_generation_command" {
  description = "Example command to generate an auth token for RDS"
  value       = module.rds.token_generation_command
}

output "search_api_endpoint" {
  description = "Endpoint of the Search API"
  value       = module.api_gateway.search_api_endpoint
}

output "search_api_custom_domain_endpoint" {
  description = "Custom domain endpoint of the Search API"
  value       = module.r53.wherecanibuythis_api_url
}

output "auth_api_ecr_repository_uri" {
  description = "ECR repository URI for the Auth API image"
  value       = module.ecr.furniture_auth_api_ecr_repo_uri
}

output "auth_api_endpoint" {
  description = "Default execute-api endpoint of the Auth API, null until enabled"
  value       = module.api_gateway.auth_api_endpoint
}

output "auth_api_custom_domain_endpoint" {
  description = "Custom domain endpoint of the Auth API, null until enabled"
  value       = module.r53.auth_api_custom_domain_url
}

output "search_v2_custom_domain_endpoint" {
  description = "Search V2 endpoint on its Gen 3 custom domain"
  value       = local.search_v2_domain_name
}

output "search_frontend_v2_ec2_public_ip" {
  description = "Persistent public IP address of the Search Frontend V2 ECS host"
  value       = module.search_frontend_v2.public_ip
}

output "search_frontend_v2_cloudfront_domain_name" {
  description = "CloudFront domain name serving Search Frontend V2"
  value       = module.r53.search_frontend_v2_cloudfront_domain_name
}

output "auth_frontend_endpoint" {
  description = "Auth frontend endpoint on its custom domain"
  value       = module.amplify.auth_app_endpoint
}

output "kafka_server_public_ip" {
  description = "Public IP of the Kafka server"
  value       = module.kafka.kafka_server_public_ip
}
