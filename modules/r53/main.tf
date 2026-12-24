terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.us_east_1]
    }
  }
}

variable "project" {
  type        = string
  description = "Project name"
}

variable "kafka_server_public_ip" {
  description = "Public IP of the Kafka EC2 instance EIP"
  type        = string
}

variable "furniture_domain_name" {
  description = "Legacy hosted zone domain name"
  type        = string
}

variable "search_v2_domain_name" {
  description = "Search V2 hosted zone domain name"
  type        = string
}

variable "search_v2_legacy_domain_name" {
  description = "Legacy Search V2 domain name"
  type        = string
}

variable "search_v2_gen3_app_domain" {
  description = "Default Amplify Gen 3 domain for Search V2"
  type        = string
}

variable "search_frontend_v2_origin_ip" {
  description = "Persistent public IP of the Search Frontend V2 ECS host"
  type        = string
}

variable "search_app_domain_name" {
  description = "Legacy Search app domain name"
  type        = string
}

resource "aws_route53_zone" "furniture_kaneel_xyz" {
  # checkov:skip=CKV2_AWS_39: "Will havw to enable DNS query logging later."
  # checkov:skip=CKV2_AWS_38: "Ignoring DNSSEC for now."
  name = var.furniture_domain_name

  tags = {
    Project = var.project
    Name    = "furniture_kaneel_xyz_r53_zone"
  }
}

resource "aws_route53_zone" "wherecanibuythis_lk" {
  # checkov:skip=CKV2_AWS_39: "Will havw to enable DNS query logging later."
  # checkov:skip=CKV2_AWS_38: "Ignoring DNSSEC for now."
  name = var.search_v2_domain_name

  tags = {
    Project = var.project
    Name    = "wherecanibuythis_lk_r53_zone"
  }
}

resource "aws_route53_record" "label_to_www" {
  zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
  name    = "label.${var.furniture_domain_name}"
  type    = "CNAME"
  ttl     = 300
  records = ["www.label.${var.furniture_domain_name}."]
}

resource "aws_route53_record" "search_to_www" {
  zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
  name    = var.search_app_domain_name
  type    = "CNAME"
  ttl     = 300
  records = ["www.${var.search_app_domain_name}."]
}

resource "aws_route53_record" "wherecanibuythis_google_site_verification" {
  zone_id = aws_route53_zone.wherecanibuythis_lk.zone_id
  name    = var.search_v2_domain_name
  type    = "TXT"
  ttl     = 300
  records = ["google-site-verification=WPqvudUrnmJNecY1PzeykY4jXoPTpM4AHv0s6ME2W9k"]
}

resource "aws_route53_record" "kafka_dns" {
  # checkov:skip=CKV2_AWS_23: Static A record intentionally points to external EIP.
  zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
  name    = "kafka.${var.furniture_domain_name}"
  type    = "A"
  ttl     = 300
  records = [var.kafka_server_public_ip]
}

resource "aws_route53_record" "metabase_dns" {
  # checkov:skip=CKV2_AWS_23: Static A record intentionally points to external EIP.
  zone_id = aws_route53_zone.furniture_kaneel_xyz.zone_id
  name    = "metabase.${var.furniture_domain_name}"
  type    = "A"
  ttl     = 300
  records = [var.kafka_server_public_ip]
}

output "namecheap_nameservers" {
  value       = aws_route53_zone.furniture_kaneel_xyz.name_servers
  description = "Copy these 4 servers and paste them into Namecheap Custom DNS"
}

output "wherecanibuythis_lk_nameservers" {
  value       = aws_route53_zone.wherecanibuythis_lk.name_servers
  description = "Nameservers to configure at the registrar for the Search V2 domain"
}

output "wherecanibuythis_lk_zone_id" {
  value       = aws_route53_zone.wherecanibuythis_lk.zone_id
  description = "Route 53 hosted zone ID for the Search V2 domain"
}

output "wherecanibuythis_site_url" {
  value       = "https://${var.search_v2_domain_name}"
  description = "URL of the Search V2 site"
}
