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

variable "search_api_base_url" {
  description = "The base URL of the search API"
  type        = string
}

variable "site_url" {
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

resource "aws_amplify_app" "furniture_search_v2_app" {
  name       = "furniture-search-v2-app"
  repository = "https://github.com/furniture-helper/furniture-search-frontend-v2"
  platform   = "WEB_COMPUTE"

  iam_service_role_arn = aws_iam_role.search_v2_amplify_service_role.arn
  compute_role_arn     = aws_iam_role.amplify_search_v2_compute_role.arn

  access_token = jsondecode(data.aws_secretsmanager_secret_version.labeller_github_token_value.secret_string)["token"]

  environment_variables = {
    API_BASE_URL             = var.search_api_base_url
    NEXT_PUBLIC_API_BASE_URL = var.search_api_base_url
    AUTH_FRONTEND_URI        = "https://${var.auth_app_domain_name}/login"
    AUTH_TOKEN_ENDPOINT      = "${var.auth_api_base_url}/oauth/token"
    AUTH_LOGOUT_ENDPOINT     = "${var.auth_api_base_url}/oauth/logout"
    SITE_URL                 = var.site_url
  }

  depends_on = [
    aws_iam_role_policy_attachment.amplify_ssr_policy_attachment
  ]

  build_spec = <<-EOT
    version: 1
    frontend:
      phases:
        preBuild:
          commands:
            - npm install
        build:
          commands:
            - printf '\nAUTH_FRONTEND_URI=%s\nAUTH_TOKEN_ENDPOINT=%s\nAUTH_LOGOUT_ENDPOINT=%s\nSITE_URL=%s\n' "$${AUTH_FRONTEND_URI:?AUTH_FRONTEND_URI is required}" "$${AUTH_TOKEN_ENDPOINT:?AUTH_TOKEN_ENDPOINT is required}" "$${AUTH_LOGOUT_ENDPOINT:?AUTH_LOGOUT_ENDPOINT is required}" "$${SITE_URL:?SITE_URL is required}" >> .env.production
            - npm run build
      artifacts:
        baseDirectory: .next
        files:
          - '**/*'
  EOT

  tags = {
    Project = var.project
    Name    = "search_v2_amplify_app"
  }
}

resource "aws_amplify_branch" "main" {
  app_id      = aws_amplify_app.furniture_search_v2_app.id
  branch_name = "main"

  framework = "Next.js - SSR"
  stage     = "PRODUCTION"

  enable_auto_build = true

  tags = {
    Project = var.project
    Name    = "search_v2_amplify_branch_main"
  }
}

resource "aws_amplify_domain_association" "this" {
  app_id      = aws_amplify_app.furniture_search_v2_app.id
  domain_name = var.search_v2_legacy_domain_name

  sub_domain {
    branch_name = aws_amplify_branch.main.branch_name
    prefix      = ""
  }

  sub_domain {
    branch_name = aws_amplify_branch.main.branch_name
    prefix      = "www"
  }
}

resource "aws_amplify_domain_association" "wherecanibuythis" {
  app_id                = aws_amplify_app.furniture_search_v2_app.id
  domain_name           = var.search_v2_domain_name
  wait_for_verification = false

  sub_domain {
    branch_name = aws_amplify_branch.main.branch_name
    prefix      = ""
  }

  sub_domain {
    branch_name = aws_amplify_branch.main.branch_name
    prefix      = "www"
  }
}

resource "aws_route53_record" "wherecanibuythis_cert_validation" {
  allow_overwrite = true
  name            = split(" ", trimspace(aws_amplify_domain_association.wherecanibuythis.certificate_verification_dns_record))[0]
  type            = split(" ", trimspace(aws_amplify_domain_association.wherecanibuythis.certificate_verification_dns_record))[1]
  records         = [split(" ", trimspace(aws_amplify_domain_association.wherecanibuythis.certificate_verification_dns_record))[2]]
  ttl             = 60
  zone_id         = var.wherecanibuythis_zone_id
}

resource "aws_route53_record" "wherecanibuythis_domain_dns" {
  for_each = {
    for sub_domain in aws_amplify_domain_association.wherecanibuythis.sub_domain :
    sub_domain.prefix => sub_domain
  }

  allow_overwrite = true
  name            = each.key == "" ? var.search_v2_domain_name : "${each.key}.${var.search_v2_domain_name}"
  type            = each.key == "" ? "A" : "CNAME"
  ttl             = each.key == "" ? null : 300
  zone_id         = var.wherecanibuythis_zone_id
  records         = each.key == "" ? null : [split(" ", trimspace(each.value.dns_record))[1]]

  dynamic "alias" {
    for_each = each.key == "" ? [true] : []

    content {
      name                   = split(" ", trimspace(each.value.dns_record))[1]
      zone_id                = "Z2FDTNDATAQYW2"
      evaluate_target_health = false
    }
  }
}

output "search_v2_app_endpoint" {
  description = "URL of the search v2 app"
  value       = aws_amplify_domain_association.this.domain_name
}

output "wherecanibuythis_app_endpoint" {
  description = "URL of the Search V2 app on its custom domain"
  value       = aws_amplify_domain_association.wherecanibuythis.domain_name
}
