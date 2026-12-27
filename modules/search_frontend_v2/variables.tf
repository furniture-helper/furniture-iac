variable "project" {
  description = "Project name"
  type        = string
}

variable "vpc_id" {
  description = "VPC where the ECS host will run"
  type        = string
}

variable "public_subnet_id" {
  description = "Public subnet for the ECS host"
  type        = string
}

variable "ecr_repository" {
  description = "ECR repository URI for the frontend container"
  type        = string
}

variable "ecs_cluster_arn" {
  description = "ARN of the existing primary ECS cluster"
  type        = string
}

variable "ecs_cluster_name" {
  description = "Name of the existing primary ECS cluster"
  type        = string
}

variable "digest_generator_ecr_repository" {
  description = "ECR repository URI for the digest generator container"
  type        = string
}

variable "rds_db_endpoint" {
  description = "Endpoint of the RDS database"
  type        = string
}

variable "rds_db_resource_id" {
  description = "Resource ID of the RDS DB instance for IAM authentication"
  type        = string
}

variable "digest_generator_db_username" {
  description = "Database username used by the digest generator"
  type        = string
}

variable "furniture_db_name" {
  description = "Name of the furniture database"
  type        = string
}

variable "notifications_queue_arn" {
  description = "ARN of the notifications SQS queue"
  type        = string
}
