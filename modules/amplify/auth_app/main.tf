data "aws_secretsmanager_secret" "labeller_github_token" {
  name = "labeller_github_token"
}

data "aws_secretsmanager_secret_version" "labeller_github_token_value" {
  secret_id = data.aws_secretsmanager_secret.labeller_github_token.id
}

variable "project" {
  description = "Project name for tagging"
  type        = string
}

variable "auth_api_base_url" {
  description = "The base URL of the Auth API"
  type        = string
}

variable "search_v2_site_url" {
  description = "The URL of the Search V2 site"
  type        = string
}

variable "auth_app_domain_name" {
  description = "Custom domain name for the Auth frontend"
  type        = string
}

variable "wherecanibuythis_zone_id" {
  description = "Route 53 hosted zone ID for wherecanibuythis.lk"
  type        = string
}

resource "aws_amplify_app" "furniture_auth_app" {
  name       = "furniture-auth-frontend"
  repository = "https://github.com/furniture-helper/furniture-auth-frontend"
  platform   = "WEB_COMPUTE"

  iam_service_role_arn = aws_iam_role.auth_amplify_service_role.arn
  compute_role_arn     = aws_iam_role.auth_amplify_compute_role.arn

  access_token = jsondecode(data.aws_secretsmanager_secret_version.labeller_github_token_value.secret_string)["token"]

  environment_variables = {
    NEXT_PUBLIC_API_BASE_URL = var.auth_api_base_url
    DEFAULT_REDIRECT_URI     = var.search_v2_site_url
  }

  build_spec = <<-EOT
    version: 1
    frontend:
      phases:
        preBuild:
          commands:
            - npm install
        build:
          commands:
            - printf '\nDEFAULT_REDIRECT_URI=%s\n' "$${DEFAULT_REDIRECT_URI:?DEFAULT_REDIRECT_URI is required}" >> .env.production
            - npm run build
      artifacts:
        baseDirectory: .next
        files:
          - '**/*'
  EOT

  depends_on = [
    aws_iam_role_policy_attachment.auth_amplify_ssr_policy_attachment
  ]

  tags = {
    Project = var.project
    Name    = "auth_amplify_app"
  }
}

resource "aws_amplify_branch" "main" {
  app_id      = aws_amplify_app.furniture_auth_app.id
  branch_name = "main"

  framework = "Next.js - SSR"
  stage     = "PRODUCTION"

  enable_auto_build = true

  tags = {
    Project = var.project
    Name    = "auth_amplify_branch_main"
  }
}

resource "aws_amplify_domain_association" "auth" {
  app_id                = aws_amplify_app.furniture_auth_app.id
  domain_name           = var.auth_app_domain_name
  wait_for_verification = false

  sub_domain {
    branch_name = aws_amplify_branch.main.branch_name
    prefix      = ""
  }
}

resource "aws_route53_record" "auth_certificate_validation" {
  allow_overwrite = true
  name            = split(" ", trimspace(aws_amplify_domain_association.auth.certificate_verification_dns_record))[0]
  type            = split(" ", trimspace(aws_amplify_domain_association.auth.certificate_verification_dns_record))[1]
  records         = [split(" ", trimspace(aws_amplify_domain_association.auth.certificate_verification_dns_record))[2]]
  ttl             = 60
  zone_id         = var.wherecanibuythis_zone_id
}

output "auth_app_endpoint" {
  description = "URL of the Auth frontend on its custom domain"
  value       = aws_amplify_domain_association.auth.domain_name
}
