variable "auth_api_rest_api_id" {
  description = "REST API ID for the Auth API"
  type        = string
  default     = ""
}

variable "auth_api_stage_name" {
  description = "Stage name for the Auth API REST API"
  type        = string
  default     = ""
}

variable "auth_api_domain_name" {
  description = "Custom domain name for the Auth API"
  type        = string
  default     = ""
}

resource "aws_acm_certificate" "auth_api_cert" {
  domain_name       = var.auth_api_domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-certificate"
  }
}

resource "aws_route53_record" "auth_api_cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.auth_api_cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.wherecanibuythis_lk.zone_id
}

resource "aws_acm_certificate_validation" "auth_api_cert_validation" {
  certificate_arn         = aws_acm_certificate.auth_api_cert.arn
  validation_record_fqdns = [for record in aws_route53_record.auth_api_cert_validation : record.fqdn]
}

resource "aws_api_gateway_domain_name" "auth_api" {
  domain_name              = var.auth_api_domain_name
  regional_certificate_arn = aws_acm_certificate_validation.auth_api_cert_validation.certificate_arn

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  security_policy = "TLS_1_2"

  tags = {
    Project = var.project
    Name    = "${var.project}-auth-api-domain"
  }
}

resource "aws_api_gateway_base_path_mapping" "auth_api" {
  api_id      = var.auth_api_rest_api_id
  stage_name  = var.auth_api_stage_name
  domain_name = aws_api_gateway_domain_name.auth_api.domain_name
}

resource "aws_route53_record" "auth_api_dns" {
  name    = aws_api_gateway_domain_name.auth_api.domain_name
  type    = "A"
  zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id

  alias {
    name                   = aws_api_gateway_domain_name.auth_api.regional_domain_name
    zone_id                = aws_api_gateway_domain_name.auth_api.regional_zone_id
    evaluate_target_health = false
  }
}

output "auth_api_custom_domain_url" {
  value = "https://${aws_api_gateway_domain_name.auth_api.domain_name}"
}
