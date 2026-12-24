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
