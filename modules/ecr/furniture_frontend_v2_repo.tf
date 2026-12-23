resource "aws_ecr_repository" "furniture_frontend_v2_ecr_repo" {
  # checkov:skip=CKV_AWS_136: "Using default encryption is acceptable for this repo"
  # checkov:skip=CKV_AWS_51: "Images are immutable except for latest"

  name                 = "furniture-helper/furniture-frontend-v2"
  image_tag_mutability = "IMMUTABLE_WITH_EXCLUSION"

  image_tag_mutability_exclusion_filter {
    filter      = "latest"
    filter_type = "WILDCARD"
  }

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = {
    Name    = "${var.project}-frontend-v2-ecr"
    Project = var.project
  }
}

output "furniture_frontend_v2_ecr_repo_uri" {
  value       = aws_ecr_repository.furniture_frontend_v2_ecr_repo.repository_url
  description = "URL of the ECR repository for the furniture frontend v2"
}

output "furniture_frontend_v2_ecr_repo_arn" {
  value       = aws_ecr_repository.furniture_frontend_v2_ecr_repo.arn
  description = "ARN of the ECR repository for the furniture frontend v2"
}

resource "aws_ecr_lifecycle_policy" "furniture_frontend_v2_lifecycle" {
  repository = aws_ecr_repository.furniture_frontend_v2_ecr_repo.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep only the latest image in the repository"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 1
        }
        action = { type = "expire" }
      }
    ]
  })
}
