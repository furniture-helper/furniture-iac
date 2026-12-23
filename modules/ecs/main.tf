terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.secondary, aws.tertiary]
    }
  }
}

moved {
  from = module.primary.module.html_minimizer_task
  to   = module.html_minimizer_task
}

variable "project" {
  description = "Project name"
  type        = string
}

variable "primary_vpc_id" {
  description = "ID of the primary VPC"
  type        = string
}

variable "primary_public_subnet_ids" {
  description = "IDs of the primary public subnets"
  type        = list(string)
}

variable "secondary_vpc_id" {
  description = "ID of the secondary VPC"
  type        = string
}

variable "secondary_public_subnet_ids" {
  description = "IDs of the secondary public subnets"
  type        = list(string)
}

variable "tertiary_vpc_id" {
  description = "ID of the tertiary VPC"
  type        = string
}

variable "tertiary_public_subnet_ids" {
  description = "IDs of the tertiary public subnets"
  type        = list(string)
}

variable "crawler_s3_bucket_name" {
  description = "Name of the S3 bucket for the crawler"
  type        = string
}

variable "crawler_s3_bucket_arn" {
  description = "ARN of the S3 bucket for the crawler"
  type        = string
}

variable "html_minimizer_ecr_repo_url" {
  description = "URL of the ECR repository for the HTML minimizer"
  type        = string
}

variable "html_minimizer_s3_bucket_name" {
  description = "Name of the S3 bucket for the HTML minimizer"
  type        = string
}

variable "html_minimizer_s3_bucket_arn" {
  description = "ARN of the S3 bucket for the HTML minimizer"
  type        = string
}

variable "anchor_tree_s3_bucket_name" {
  description = "Name of the S3 bucket for the anchor tree"
  type        = string
}

variable "anchor_tree_s3_bucket_arn" {
  description = "ARN of the S3 bucket for the anchor tree"
  type        = string
}

variable "database_credentials_secret_arn" {
  description = "ARN of the secret containing database credentials"
  type        = string
}

variable "crawler_db_username" {
  description = "Database username used by crawler workloads"
  type        = string
}

variable "minimizer_db_username" {
  description = "Database username used by HTML minimizer workloads"
  type        = string
}

variable "anchor_tree_generator_db_username" {
  description = "Database username used by anchor tree generator workloads"
  type        = string
}

variable "ecs_classifier_db_username" {
  description = "Database username used by page classifier workloads"
  type        = string
}

variable "ecs_extractor_db_username" {
  description = "Database username used by information extractor workloads"
  type        = string
}

variable "ecs_analytics_db_username" {
  description = "Database username used by analytics workloads"
  type        = string
}

variable "ecs_embedder_db_username" {
  description = "Database username used by product embedder workloads"
  type        = string
}

variable "lightweight_crawler_db_username" {
  description = "Database username used by lightweight crawler workloads"
  type        = string
}

variable "rds_db_endpoint" {
  description = "Endpoint of the RDS database"
  type        = string
}

variable "rds_db_resource_id" {
  description = "Resource ID of the RDS DB instance for IAM auth"
  type        = string
}

variable "shared_services_region" {
  description = "Region where the crawler's shared AWS services live"
  type        = string
}

variable "crawler_sqs_queue_url" {
  description = "URL of the primary SQS queue for the crawler"
  type        = string
}

variable "crawler_sqs_queue_arn" {
  description = "ARN of the primary SQS queue for the crawler"
  type        = string
}

variable "secondary_crawler_sqs_queue_url" {
  description = "URL of the secondary SQS queue for the crawler"
  type        = string
}

variable "secondary_crawler_sqs_queue_arn" {
  description = "ARN of the secondary SQS queue for the crawler"
  type        = string
}

variable "tertiary_crawler_sqs_queue_url" {
  description = "URL of the tertiary SQS queue for the crawler"
  type        = string
}

variable "tertiary_crawler_sqs_queue_arn" {
  description = "ARN of the tertiary SQS queue for the crawler"
  type        = string
}

variable "primary_crawler_schedule_expression" {
  description = "EventBridge schedule expression for the primary-region crawler task"
  type        = string
}

variable "secondary_crawler_schedule_expression" {
  description = "EventBridge schedule expression for the secondary-region crawler task"
  type        = string
}

variable "tertiary_crawler_schedule_expression" {
  description = "EventBridge schedule expression for the tertiary-region crawler task"
  type        = string
}

variable "crawler_ecr_repo_urls" {
  description = "URL of the ECR repository for the crawler"
  type        = map(string)
}

variable "rds_sg_id" {
  description = "Security group ID for the RDS database"
  type        = string
}

variable "kafka_public_ip" {
  description = "Public IP address of the Kafka cluster"
  type        = string
}

variable "database_credentials_secret_name" {
  description = "Name of the secret containing database credentials"
  type        = string
}

variable "analytics_ecr_repo_url" {
  description = "URL of the ECR repository for the analytics task"
  type        = string
}

variable "anchor_tree_generator_ecr_repo_url" {
  description = "URL of the ECR repository for the anchor tree generator task"
  type        = string
}

variable "page_classifier_ecr_repo_url" {
  description = "URL of the ECR repository for the page classifier task"
  type        = string
}

variable "information_extractor_ecr_repo_url" {
  description = "URL of the ECR repository for the information extractor task"
  type        = string
}

variable "product_embedder_ecr_repo_url" {
  description = "URL of the ECR repository for the product embedder task"
  type        = string
}

variable "lightweight_crawler_v2_ecr_repo_url" {
  description = "URL of the ECR repository for the lightweight crawler v2 task"
  type        = string
}

variable "furniture_db_name" {
  description = "Name of the furniture database"
  type        = string
}

module "primary" {
  source = "./crawler_region"

  project                         = var.project
  cluster_name                    = "${var.project}-cluster"
  cluster_tag_name                = "${var.project}-ecs-cluster"
  vpc_id                          = var.primary_vpc_id
  crawler_s3_bucket_name          = var.crawler_s3_bucket_name
  crawler_s3_bucket_arn           = var.crawler_s3_bucket_arn
  database_credentials_secret_arn = var.database_credentials_secret_arn
  rds_db_endpoint                 = var.rds_db_endpoint
  shared_services_region          = var.shared_services_region
  crawler_db_username             = var.crawler_db_username
  crawler_sqs_queue_url           = var.crawler_sqs_queue_url
  crawler_sqs_queue_arn           = var.crawler_sqs_queue_arn
  crawler_schedule_expression     = var.primary_crawler_schedule_expression
  crawler_ecr_repo_urls           = var.crawler_ecr_repo_urls
  rds_sg_id                       = var.rds_sg_id
  rds_db_resource_id              = var.rds_db_resource_id
  subnet_ids                      = var.primary_public_subnet_ids
  kafka_public_ip                 = var.kafka_public_ip
  navigation_timeout_s            = 30
  furniture_db_name               = var.furniture_db_name
}

module "secondary" {
  source = "./crawler_region"
  providers = {
    aws = aws.secondary
  }

  project                         = var.project
  cluster_name                    = "${var.project}-secondary-cluster"
  cluster_tag_name                = "${var.project}-ecs-secondary-cluster"
  crawler_ecr_repo_urls           = var.crawler_ecr_repo_urls
  crawler_s3_bucket_arn           = var.crawler_s3_bucket_arn
  crawler_s3_bucket_name          = var.crawler_s3_bucket_name
  crawler_sqs_queue_arn           = var.secondary_crawler_sqs_queue_arn
  crawler_sqs_queue_url           = var.secondary_crawler_sqs_queue_url
  database_credentials_secret_arn = var.database_credentials_secret_arn
  rds_db_endpoint                 = var.rds_db_endpoint
  shared_services_region          = var.shared_services_region
  crawler_db_username             = var.crawler_db_username
  rds_db_resource_id              = var.rds_db_resource_id
  crawler_schedule_expression     = var.secondary_crawler_schedule_expression
  subnet_ids                      = var.secondary_public_subnet_ids
  vpc_id                          = var.secondary_vpc_id
  kafka_public_ip                 = var.kafka_public_ip
  navigation_timeout_s            = 60
  furniture_db_name               = var.furniture_db_name
}

module "tertiary" {
  source = "./crawler_region"
  providers = {
    aws = aws.tertiary
  }

  project                         = var.project
  cluster_name                    = "${var.project}-tertiary-cluster"
  cluster_tag_name                = "${var.project}-ecs-tertiary-cluster"
  crawler_ecr_repo_urls           = var.crawler_ecr_repo_urls
  crawler_s3_bucket_arn           = var.crawler_s3_bucket_arn
  crawler_s3_bucket_name          = var.crawler_s3_bucket_name
  crawler_sqs_queue_arn           = var.tertiary_crawler_sqs_queue_arn
  crawler_sqs_queue_url           = var.tertiary_crawler_sqs_queue_url
  database_credentials_secret_arn = var.database_credentials_secret_arn
  rds_db_endpoint                 = var.rds_db_endpoint
  shared_services_region          = var.shared_services_region
  crawler_db_username             = var.crawler_db_username
  rds_db_resource_id              = var.rds_db_resource_id
  crawler_schedule_expression     = var.tertiary_crawler_schedule_expression
  subnet_ids                      = var.tertiary_public_subnet_ids
  vpc_id                          = var.tertiary_vpc_id
  kafka_public_ip                 = var.kafka_public_ip
  navigation_timeout_s            = 90
  furniture_db_name               = var.furniture_db_name
}

module "html_minimizer_task" {
  source                          = "./primary/html_minimizer"
  anchor_tree_s3_bucket_arn       = var.anchor_tree_s3_bucket_arn
  anchor_tree_s3_bucket_name      = var.anchor_tree_s3_bucket_name
  database_credentials_secret_arn = var.database_credentials_secret_arn
  ecr_repo_url                    = var.html_minimizer_ecr_repo_url
  image_tag                       = "latest"
  minimized_html_s3_bucket_arn    = var.html_minimizer_s3_bucket_arn
  minimized_html_s3_bucket_name   = var.html_minimizer_s3_bucket_name
  project                         = var.project
  raw_html_s3_bucket_arn          = var.crawler_s3_bucket_arn
  raw_html_s3_bucket_name         = var.crawler_s3_bucket_name
  rds_db_endpoint                 = var.rds_db_endpoint
  rds_db_resource_id              = var.rds_db_resource_id
  shared_services_region          = var.shared_services_region
  minimizer_db_username           = var.minimizer_db_username
  task_execution_role_arn         = module.primary.task_execution_role_arn
  furniture_cluster_arn           = module.primary.ecs_cluster_arn
  security_group_ids              = [module.primary.ecs_tasks_sg_id]
  subnet_ids                      = var.primary_public_subnet_ids
  kafka_broker_urls               = var.kafka_public_ip
}

module "analytics_task" {
  source                           = "./primary/analytics"
  database_credentials_secret_arn  = var.database_credentials_secret_arn
  ecs_analytics_db_username        = var.ecs_analytics_db_username
  ecr_repo_url                     = var.analytics_ecr_repo_url
  image_tag                        = "latest"
  project                          = var.project
  rds_db_endpoint                  = var.rds_db_endpoint
  rds_db_resource_id               = var.rds_db_resource_id
  shared_services_region           = var.shared_services_region
  task_execution_role_arn          = module.primary.task_execution_role_arn
  furniture_cluster_arn            = module.primary.ecs_cluster_arn
  security_group_ids               = [module.primary.ecs_tasks_sg_id]
  subnet_ids                       = var.primary_public_subnet_ids
  database_credentials_secret_name = var.database_credentials_secret_name
  kafka_brokers                    = var.kafka_public_ip
}

module "anchor_tree_generator_task" {
  source                            = "./primary/anchor_tree_generator"
  anchor_tree_s3_bucket_arn         = var.anchor_tree_s3_bucket_arn
  anchor_tree_s3_bucket_name        = var.anchor_tree_s3_bucket_name
  anchor_tree_generator_db_username = var.anchor_tree_generator_db_username
  database_credentials_secret_arn   = var.database_credentials_secret_arn
  ecr_repo_url                      = var.anchor_tree_generator_ecr_repo_url
  image_tag                         = "latest"
  project                           = var.project
  raw_html_s3_bucket_arn            = var.crawler_s3_bucket_arn
  raw_html_s3_bucket_name           = var.crawler_s3_bucket_name
  rds_db_endpoint                   = var.rds_db_endpoint
  rds_db_resource_id                = var.rds_db_resource_id
  shared_services_region            = var.shared_services_region
  task_execution_role_arn           = module.primary.task_execution_role_arn
  furniture_cluster_arn             = module.primary.ecs_cluster_arn
  security_group_ids                = [module.primary.ecs_tasks_sg_id]
  subnet_ids                        = var.primary_public_subnet_ids
}

module "page_classifier_task" {
  source                          = "./primary/page_classifier"
  database_credentials_secret_arn = var.database_credentials_secret_arn
  ecs_classifier_db_username      = var.ecs_classifier_db_username
  ecr_repo_url                    = var.page_classifier_ecr_repo_url
  image_tag                       = "latest"
  kafka_broker_urls               = var.kafka_public_ip
  minimized_pages_bucket_name     = var.html_minimizer_s3_bucket_name
  minimized_html_s3_bucket_arn    = var.html_minimizer_s3_bucket_arn
  project                         = var.project
  rds_db_endpoint                 = var.rds_db_endpoint
  rds_db_resource_id              = var.rds_db_resource_id
  shared_services_region          = var.shared_services_region
  task_execution_role_arn         = module.primary.task_execution_role_arn
  furniture_cluster_arn           = module.primary.ecs_cluster_arn
  security_group_ids              = [module.primary.ecs_tasks_sg_id]
  subnet_ids                      = var.primary_public_subnet_ids
}

module "information_extractor_task" {
  source                          = "./primary/information_extractor"
  database_credentials_secret_arn = var.database_credentials_secret_arn
  ecs_extractor_db_username       = var.ecs_extractor_db_username
  ecr_repo_url                    = var.information_extractor_ecr_repo_url
  image_tag                       = "latest"
  kafka_broker_urls               = var.kafka_public_ip
  minimized_pages_bucket_name     = var.html_minimizer_s3_bucket_name
  minimized_html_s3_bucket_arn    = var.html_minimizer_s3_bucket_arn
  project                         = var.project
  rds_db_endpoint                 = var.rds_db_endpoint
  rds_db_resource_id              = var.rds_db_resource_id
  shared_services_region          = var.shared_services_region
  task_execution_role_arn         = module.primary.task_execution_role_arn
  furniture_cluster_arn           = module.primary.ecs_cluster_arn
  security_group_ids              = [module.primary.ecs_tasks_sg_id]
  subnet_ids                      = var.primary_public_subnet_ids
}

module "product_embedder_task" {
  source                          = "./primary/product_embedder"
  database_credentials_secret_arn = var.database_credentials_secret_arn
  ecs_embedder_db_username        = var.ecs_embedder_db_username
  ecr_repo_url                    = var.product_embedder_ecr_repo_url
  image_tag                       = "latest"
  kafka_broker_urls               = var.kafka_public_ip
  minimized_html_s3_bucket_arn    = var.html_minimizer_s3_bucket_arn
  minimized_html_s3_bucket_name   = var.html_minimizer_s3_bucket_name
  project                         = var.project
  rds_db_endpoint                 = var.rds_db_endpoint
  rds_db_resource_id              = var.rds_db_resource_id
  shared_services_region          = var.shared_services_region
  task_execution_role_arn         = module.primary.task_execution_role_arn
  furniture_cluster_arn           = module.primary.ecs_cluster_arn
  security_group_ids              = [module.primary.ecs_tasks_sg_id]
  subnet_ids                      = var.primary_public_subnet_ids
}

module "lightweight_crawler_v2_task" {
  source                          = "./primary/lightweight_crawler_v2"
  ecr_repo_url                    = var.lightweight_crawler_v2_ecr_repo_url
  image_tag                       = "latest"
  lightweight_crawler_db_username = var.lightweight_crawler_db_username
  kafka_public_ip                 = var.kafka_public_ip
  furniture_db_name               = var.furniture_db_name
  project                         = var.project
  rds_db_endpoint                 = var.rds_db_endpoint
  rds_db_resource_id              = var.rds_db_resource_id
  shared_services_region          = var.shared_services_region
  task_execution_role_arn         = module.primary.task_execution_role_arn
  furniture_cluster_arn           = module.primary.ecs_cluster_arn
  security_group_ids              = [module.primary.ecs_tasks_sg_id]
  subnet_ids                      = var.primary_public_subnet_ids
}

output "ecs_primary_tasks_sg_id" {
  description = "Security group ID for ECS primary tasks"
  value       = module.primary.ecs_tasks_sg_id
}

output "ecs_secondary_tasks_sg_id" {
  description = "Security group ID for ECS secondary tasks"
  value       = module.secondary.ecs_tasks_sg_id
}

output "ecs_tertiary_tasks_sg_id" {
  description = "Security group ID for ECS tertiary tasks"
  value       = module.tertiary.ecs_tasks_sg_id
}

output "primary_ecs_cluster_arn" {
  description = "ARN of the primary ECS cluster"
  value       = module.primary.ecs_cluster_arn
}

output "primary_ecs_cluster_name" {
  description = "Name of the primary ECS cluster"
  value       = module.primary.ecs_cluster_name
}
