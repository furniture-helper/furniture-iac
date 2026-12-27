package terraform.tags

# 1. Tags you want to enforce
required_tags := {"Name", "Project"}

# 2. Resources that DO NOT support tags (The Exception List)
# You must maintain this. If a build fails on a valid resource, add it here.
ignored_resources := {
    "aws_eip_association",
    "aws_route_table_association",
    "aws_main_route_table_association",
    "aws_security_group_rule",
    "aws_iam_role_policy_attachment",
    "aws_iam_user_policy_attachment",
    "aws_lb_listener",
    "aws_lb_target_group_attachment",
    "aws_autoscaling_attachment",
    "aws_iam_role_policy",
    "aws_cloudwatch_event_target",
    "aws_s3_bucket_lifecycle_configuration",
    "aws_s3_bucket_public_access_block",
    "aws_s3_bucket_server_side_encryption_configuration",
    "aws_s3_bucket_versioning",
    "aws_ecs_cluster_capacity_providers",
    "aws_ecr_repository_policy",
    "aws_sqs_queue_policy",
    "aws_lambda_permission",
    "aws_ecr_lifecycle_policy",
    "random_string",
    "random_password",
    "tls_private_key",
    "aws_amplify_domain_association",
    "aws_route53_hosted_zone_dnssec",
    "aws_route53_record",
    "aws_apigatewayv2_integration",
    "aws_apigatewayv2_route",
    "aws_api_gateway_account",
    "aws_api_gateway_base_path_mapping",
    "aws_api_gateway_deployment",
    "aws_api_gateway_gateway_response",
    "aws_api_gateway_integration",
    "aws_api_gateway_method",
    "aws_api_gateway_method_settings",
    "aws_api_gateway_resource",
    "aws_acm_certificate_validation",
    "aws_apigatewayv2_api_mapping",
    "aws_ecr_replication_configuration",
    "aws_autoscaling_group",
    "aws_secretsmanager_secret_version",
    "postgresql_grant",
    "postgresql_role",
    "aws_cloudfront_cache_policy",
}

deny contains msg if {
    # Loop through all resources in the plan
    resource := input.resource_changes[_]

    # Check 1: Must be a managed resource
    resource.mode == "managed"

    # Check 2: Must NOT be in our ignored list
    not ignored_resources[resource.type]

    # Check 3: Ignore resources being deleted
    not is_being_deleted(resource)

    # Logic: Get the tags (default to empty object if missing)
    tags := object.get(resource.change.after, "tags", {})

    # Check: Loop through required tags
    req_tag := required_tags[_]

    # Fail if the tag is missing
    not tags[req_tag]

    msg := sprintf(
        "Resource '%v' (Type: %v) is missing required tag: '%v'. (If this resource does not support tags, add it to 'ignored_resources' in tags.rego)",
        [resource.address, resource.type, req_tag]
    )
}

is_being_deleted(r) if {
    r.change.actions[_] == "delete"
    count(r.change.actions) == 1
}