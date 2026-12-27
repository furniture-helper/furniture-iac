moved {
  from = aws_route53_record.search_v2_gen3_routing["wherecanibuythis_apex"]
  to   = aws_route53_record.search_v2_routing["wherecanibuythis_apex"]
}

moved {
  from = aws_route53_record.search_v2_gen3_routing["wherecanibuythis_www"]
  to   = aws_route53_record.search_v2_routing["wherecanibuythis_www"]
}

resource "aws_route53_record" "search_v2_routing" {
  for_each = {
    wherecanibuythis_apex = {
      zone_id              = aws_route53_zone.wherecanibuythis_lk.zone_id
      name                 = var.search_v2_domain_name
      type                 = "A"
      ttl                  = null
      records              = null
      use_cloudfront_alias = true
    }
    wherecanibuythis_www = {
      zone_id              = aws_route53_zone.wherecanibuythis_lk.zone_id
      name                 = "www.${var.search_v2_domain_name}"
      type                 = "A"
      ttl                  = null
      records              = null
      use_cloudfront_alias = true
    }
  }

  allow_overwrite = true
  zone_id         = each.value.zone_id
  name            = each.value.name
  type            = each.value.type
  ttl             = each.value.ttl
  records         = each.value.records

  dynamic "alias" {
    for_each = each.value.use_cloudfront_alias ? [true] : []

    content {
      name                   = aws_cloudfront_distribution.search_frontend_v2.domain_name
      zone_id                = aws_cloudfront_distribution.search_frontend_v2.hosted_zone_id
      evaluate_target_health = false
    }
  }
}
