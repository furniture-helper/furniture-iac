resource "aws_route53_record" "search_v2_gen3_routing" {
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
    legacy_apex = {
      zone_id              = aws_route53_zone.furniture_kaneel_xyz.zone_id
      name                 = var.search_v2_legacy_domain_name
      type                 = "CNAME"
      ttl                  = 300
      records              = ["${var.search_v2_gen3_app_domain}."]
      use_cloudfront_alias = false
    }
    legacy_www = {
      zone_id              = aws_route53_zone.furniture_kaneel_xyz.zone_id
      name                 = "www.${var.search_v2_legacy_domain_name}"
      type                 = "CNAME"
      ttl                  = 300
      records              = ["${var.search_v2_gen3_app_domain}."]
      use_cloudfront_alias = false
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

resource "aws_route53_record" "search_v2_gen3_verification" {
  for_each = {
    wherecanibuythis_apex_certificate = {
      zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id
      name    = "_c57025c802ad7d143bfe0a64e80fe314.${var.search_v2_domain_name}"
      type    = "CNAME"
      records = ["_75e6f9e727e418e35d2db9065000c94d.wzccmgtwzk.acm-validations.aws."]
    }
    wherecanibuythis_apex_ownership = {
      zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id
      name    = "_amplify-challenge.${var.search_v2_domain_name}"
      type    = "TXT"
      records = ["amplify-domain-verification=90ee261e-62c4-40ee-a8a1-645e69643576"]
    }
    wherecanibuythis_www_certificate = {
      zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id
      name    = "_ae8b36a590738e783710d790965d57ac.www.${var.search_v2_domain_name}"
      type    = "CNAME"
      records = ["_dae94a5c61d2a5da6083a9478a040f0f.wzccmgtwzk.acm-validations.aws."]
    }
    wherecanibuythis_www_ownership = {
      zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id
      name    = "_amplify-challenge.www.${var.search_v2_domain_name}"
      type    = "TXT"
      records = ["amplify-domain-verification=36d9849a-92fb-451b-9489-045c1fe390a7"]
    }
    legacy_apex_certificate = {
      zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
      name    = "_361a7fb1b7125e5367bbae4f6dd51a38.${var.search_v2_legacy_domain_name}"
      type    = "CNAME"
      records = ["_54207a5c0f6a39b2cdd4a9045494c5bd.wzccmgtwzk.acm-validations.aws."]
    }
    legacy_apex_ownership = {
      zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
      name    = "_amplify-challenge.${var.search_v2_legacy_domain_name}"
      type    = "TXT"
      records = ["amplify-domain-verification=779858ec-0d8e-4b19-bee3-ae4ca3b0b176"]
    }
    legacy_www_certificate = {
      zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
      name    = "_e9d99ae8de25014e77950e41640f312f.www.${var.search_v2_legacy_domain_name}"
      type    = "CNAME"
      records = ["_3193029ad3554b952985d0cd05b72ee3.wzccmgtwzk.acm-validations.aws."]
    }
    legacy_www_ownership = {
      zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
      name    = "_amplify-challenge.www.${var.search_v2_legacy_domain_name}"
      type    = "TXT"
      records = ["amplify-domain-verification=58682da9-a393-47f6-9d0d-777d9a96b547"]
    }
  }

  allow_overwrite = true
  zone_id         = each.value.zone_id
  name            = each.value.name
  type            = each.value.type
  ttl             = 300
  records         = each.value.records
}
