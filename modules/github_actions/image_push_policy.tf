variable "crawler_repo_arn" {
  description = "ECR repository ARN for the furniture crawler"
  type        = string
}

variable "lightweight_crawler_v2_repo_arn" {
  description = "ECR repository ARN for the furniture lightweight crawler v2"
  type        = string
}

variable "crawler_queue_manager_repo_arn" {
  description = "ECR repository ARN for the furniture crawler queue manager"
  type        = string
}

variable "html_minimizer_repo_arn" {
  description = "ECR repository ARN for the furniture html minimizer"
  type        = string
}

variable "search_api_repo_arn" {
  description = "ECR repository ARN for the furniture search api"
  type        = string
}

variable "auth_api_repo_arn" {
  description = "ECR repository ARN for the furniture auth api"
  type        = string
}

variable "analytics_repo_arn" {
  description = "ECR repository ARN for the furniture analytics"
  type        = string
}

variable "anchor_tree_generator_repo_arn" {
  description = "ECR repository ARN for the anchor tree generator"
  type        = string
}

variable "page_classifier_repo_arn" {
  description = "ECR repository ARN for the furniture page classifier"
  type        = string
}

variable "information_extractor_repo_arn" {
  description = "ECR repository ARN for the information extractor"
  type        = string
}

variable "frontend_v2_repo_arn" {
  description = "ECR repository ARN for the furniture frontend v2"
  type        = string
}

variable "product_embedder_repo_arn" {
  description = "ECR repository ARN for the product embedder"
  type        = string
}

variable "digest_generator_repo_arn" {
  description = "ECR repository ARN for the furniture digest generator"
  type        = string
}

data "aws_iam_policy_document" "ecr_push" {
  statement {
    sid    = "GetAuthorization"
    effect = "Allow"
    actions = [
      "ecr:GetAuthorizationToken"
    ]
    resources = ["*"]
  }

  statement {
    sid    = "AllowECRPush"
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:PutImage",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:DescribeRepositories",
      "ecr:CreateRepository",
      "ecr:ListTagsForResource"
    ]
    resources = [
      var.crawler_repo_arn,
      var.lightweight_crawler_v2_repo_arn,
      var.crawler_queue_manager_repo_arn,
      var.html_minimizer_repo_arn,
      var.search_api_repo_arn,
      var.auth_api_repo_arn,
      var.analytics_repo_arn,
      var.anchor_tree_generator_repo_arn,
      var.page_classifier_repo_arn,
      var.information_extractor_repo_arn,
      var.product_embedder_repo_arn,
      var.frontend_v2_repo_arn,
      var.digest_generator_repo_arn
    ]
  }
}
