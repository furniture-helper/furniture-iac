resource "aws_cloudfront_cache_policy" "search_frontend_v2" {
  name        = "${var.project}-search-frontend-v2"
  comment     = "Cache search frontend responses by query string with a 60-second default TTL."
  default_ttl = 60
  max_ttl     = 86400
  min_ttl     = 0

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "all"
    }

    enable_accept_encoding_gzip   = true
    enable_accept_encoding_brotli = true
  }
}

data "aws_cloudfront_origin_request_policy" "all_viewer_except_host_header" {
  name = "Managed-AllViewerExceptHostHeader"
}

data "aws_cloudfront_response_headers_policy" "security_headers" {
  name = "Managed-SecurityHeadersPolicy"
}

resource "aws_route53_record" "search_frontend_v2_origin" {
  zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id
  name    = "origin.${var.search_v2_domain_name}"
  type    = "A"
  ttl     = 60
  records = [var.search_frontend_v2_origin_ip]
}

resource "aws_acm_certificate" "search_frontend_v2" {
  provider                  = aws.us_east_1
  domain_name               = var.search_v2_domain_name
  subject_alternative_names = ["www.${var.search_v2_domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2"
  }
}

resource "aws_route53_record" "search_frontend_v2_certificate_validation" {
  for_each = {
    for option in aws_acm_certificate.search_frontend_v2.domain_validation_options :
    option.domain_name => {
      name  = option.resource_record_name
      type  = option.resource_record_type
      value = option.resource_record_value
    }
  }

  allow_overwrite = true
  zone_id         = aws_route53_zone.wherecanibuythis_lk.zone_id
  name            = each.value.name
  type            = each.value.type
  ttl             = 60
  records         = [each.value.value]
}

resource "aws_acm_certificate_validation" "search_frontend_v2" {
  provider                = aws.us_east_1
  certificate_arn         = aws_acm_certificate.search_frontend_v2.arn
  validation_record_fqdns = [for record in aws_route53_record.search_frontend_v2_certificate_validation : record.fqdn]
}

resource "aws_wafv2_web_acl" "search_frontend_v2" {
  # checkov:skip=CKV2_AWS_31: "Logging not yet required for this web ACL"
  provider = aws.us_east_1
  name     = "${var.project}-search-frontend-v2"
  scope    = "CLOUDFRONT"

  default_action {
    allow {}
  }

  rule {
    name     = "RateLimitPerIp"
    priority = 0

    action {
      block {}
    }

    statement {
      rate_based_statement {
        limit                 = 1000
        aggregate_key_type    = "IP"
        evaluation_window_sec = 300
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "search-frontend-v2-rate-limit"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 1

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "search-frontend-v2-common"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "search-frontend-v2-known-bad"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "AWSManagedRulesAnonymousIpList"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesAnonymousIpList"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "search-frontend-v2-anonymous-ip"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "search-frontend-v2"
    sampled_requests_enabled   = true
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2"
  }
}

resource "aws_cloudfront_distribution" "search_frontend_v2" {
  # checkov:skip=CKV_AWS_86: "CloudFront standard logging v2 delivers access logs to CloudWatch Logs; Checkov only recognizes legacy S3 logging_config"
  # checkov:skip=CKV_AWS_374: "Geo restriction is not required for this distribution"
  # checkov:skip=CKV_AWS_310: "Failover not required for this distribution"
  # checkov:skip=CKV_AWS_305: "NextJS handles root path routing, so no default root object is required"
  enabled         = true
  is_ipv6_enabled = true
  aliases         = [var.search_v2_domain_name, "www.${var.search_v2_domain_name}"]
  price_class     = "PriceClass_100"
  web_acl_id      = aws_wafv2_web_acl.search_frontend_v2.arn

  origin {
    domain_name = "origin.${var.search_v2_domain_name}"
    origin_id   = "search-frontend-v2-ec2"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    allowed_methods            = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods             = ["GET", "HEAD"]
    target_origin_id           = "search-frontend-v2-ec2"
    viewer_protocol_policy     = "redirect-to-https"
    compress                   = true
    cache_policy_id            = aws_cloudfront_cache_policy.search_frontend_v2.id
    origin_request_policy_id   = data.aws_cloudfront_origin_request_policy.all_viewer_except_host_header.id
    response_headers_policy_id = data.aws_cloudfront_response_headers_policy.security_headers.id
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.search_frontend_v2.certificate_arn
    minimum_protocol_version = "TLSv1.2_2021"
    ssl_support_method       = "sni-only"
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2"
  }

  depends_on = [aws_route53_record.search_frontend_v2_origin]
}

resource "aws_cloudwatch_log_group" "search_frontend_v2_cloudfront_access" {
  provider = aws.us_east_1

  # checkov:skip=CKV_AWS_338: "Access logs are retained for 14 days to manage costs"
  # checkov:skip=CKV_AWS_158: "KMS encryption is not required for this log group"
  name              = "/aws/vendedlogs/cloudfront/${var.project}-search-frontend-v2"
  retention_in_days = 14

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-cloudfront-access"
  }
}

resource "aws_cloudwatch_log_delivery_source" "search_frontend_v2_cloudfront_access" {
  provider = aws.us_east_1

  name         = "${var.project}-search-frontend-v2-cloudfront-access"
  log_type     = "ACCESS_LOGS"
  resource_arn = aws_cloudfront_distribution.search_frontend_v2.arn

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-cloudfront-access"
  }
}

resource "aws_cloudwatch_log_delivery_destination" "search_frontend_v2_cloudfront_access" {
  provider = aws.us_east_1

  name          = "${var.project}-search-frontend-v2-cloudfront-access"
  output_format = "json"

  delivery_destination_configuration {
    destination_resource_arn = aws_cloudwatch_log_group.search_frontend_v2_cloudfront_access.arn
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-cloudfront-access"
  }
}

resource "aws_cloudwatch_log_delivery" "search_frontend_v2_cloudfront_access" {
  provider = aws.us_east_1

  delivery_source_name     = aws_cloudwatch_log_delivery_source.search_frontend_v2_cloudfront_access.name
  delivery_destination_arn = aws_cloudwatch_log_delivery_destination.search_frontend_v2_cloudfront_access.arn

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-cloudfront-access"
  }
}

resource "aws_route53_record" "search_frontend_v2_ipv6" {
  for_each = toset([
    var.search_v2_domain_name,
    "www.${var.search_v2_domain_name}"
  ])

  allow_overwrite = true
  zone_id         = aws_route53_zone.wherecanibuythis_lk.zone_id
  name            = each.value
  type            = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.search_frontend_v2.domain_name
    zone_id                = aws_cloudfront_distribution.search_frontend_v2.hosted_zone_id
    evaluate_target_health = false
  }
}

output "search_frontend_v2_cloudfront_domain_name" {
  description = "CloudFront distribution domain name for Search Frontend V2"
  value       = aws_cloudfront_distribution.search_frontend_v2.domain_name
}
