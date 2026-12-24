data "aws_region" "current" {}

data "aws_ssm_parameter" "ecs_optimized_arm64_ami" {
  name = "/aws/service/ecs/optimized-ami/amazon-linux-2023/arm64/recommended/image_id"
}

data "aws_ec2_managed_prefix_list" "cloudfront_origin_facing" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

locals {
  image_tag = "78d21914e37677b5a0172feb9842b0d3ed3ddaa5"
}

resource "aws_security_group" "search_frontend_v2_host" {
  # checkov:skip=CKV_AWS_382: "Requires egress to the internet for ECS agent and SSM agent to function"
  name        = "${var.project}-search-frontend-v2-host"
  description = "Allow HTTP requests from CloudFront only"
  vpc_id      = var.vpc_id

  ingress {
    description     = "CloudFront origin-facing traffic"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    prefix_list_ids = [data.aws_ec2_managed_prefix_list.cloudfront_origin_facing.id]
  }

  egress {
    description = "Allow outbound internet access"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-host"
  }
}

resource "aws_instance" "search_frontend_v2" {
  # checkov:skip=CKV_AWS_126: "Detailed monitoring is too expensive for this instance"
  ami                         = data.aws_ssm_parameter.ecs_optimized_arm64_ami.value
  instance_type               = "t4g.small"
  subnet_id                   = var.public_subnet_id
  vpc_security_group_ids      = [aws_security_group.search_frontend_v2_host.id]
  iam_instance_profile        = aws_iam_instance_profile.ecs_instance.name
  associate_public_ip_address = false
  ebs_optimized               = true
  user_data                   = <<-EOT
    #!/bin/bash
    echo "ECS_CLUSTER=${var.ecs_cluster_name}" >> /etc/ecs/ecs.config
  EOT

  root_block_device {
    encrypted             = true
    volume_size           = 30
    volume_type           = "gp3"
    delete_on_termination = true
  }

  lifecycle {
    ignore_changes = [associate_public_ip_address]
  }

  metadata_options {
    http_endpoint          = "enabled"
    http_tokens            = "required"
    instance_metadata_tags = "enabled"
  }

  depends_on = [
    aws_iam_role_policy_attachment.ecs_instance,
    aws_iam_role_policy_attachment.ssm_instance
  ]

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-ecs-host"
  }
}

resource "aws_eip" "search_frontend_v2" {
  domain = "vpc"

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-eip"
  }
}

resource "aws_eip_association" "search_frontend_v2" {
  instance_id   = aws_instance.search_frontend_v2.id
  allocation_id = aws_eip.search_frontend_v2.id
}

resource "aws_cloudwatch_log_group" "search_frontend_v2" {
  # checkov:skip=CKV_AWS_338: "CloudWatch log group retention is set to 14 days, which is sufficient for this application"
  # checkov:skip=CKV_AWS_158: "KMS encryption is not required for this log group"
  name              = "/aws/ecs/search-frontend-v2"
  retention_in_days = 14

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2"
  }
}

resource "aws_ecs_task_definition" "search_frontend_v2" {
  family                   = "${var.project}-search-frontend-v2"
  requires_compatibilities = ["EC2"]
  network_mode             = "bridge"
  cpu                      = 256
  memory                   = 1024
  execution_role_arn       = aws_iam_role.task_execution.arn
  container_definitions = jsonencode([
    {
      name                   = "search-frontend-v2"
      image                  = "${var.ecr_repository}:${local.image_tag}"
      essential              = true
      readonlyRootFilesystem = true
      portMappings = [
        {
          containerPort = 3000
          hostPort      = 80
          protocol      = "tcp"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.search_frontend_v2.name
          "awslogs-region"        = data.aws_region.current.region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "ARM64"
  }

  lifecycle {
    precondition {
      condition     = local.image_tag != ""
      error_message = "Set local.image_tag in modules/search_frontend_v2/ecs.tf before running Terraform."
    }
  }

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-task"
  }
}

resource "aws_ecs_service" "search_frontend_v2" {
  name                               = "${var.project}-search-frontend-v2"
  cluster                            = var.ecs_cluster_arn
  task_definition                    = aws_ecs_task_definition.search_frontend_v2.arn
  desired_count                      = 1
  launch_type                        = "EC2"
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  ordered_placement_strategy {
    type  = "binpack"
    field = "memory"
  }

  depends_on = [
    aws_instance.search_frontend_v2,
    aws_iam_role_policy_attachment.task_execution
  ]

  tags = {
    Project = var.project
    Name    = "${var.project}-search-frontend-v2-service"
  }
}

output "public_ip" {
  description = "Persistent public IP address of the ECS host"
  value       = aws_eip_association.search_frontend_v2.public_ip
}

output "instance_id" {
  description = "EC2 instance ID of the ECS host"
  value       = aws_instance.search_frontend_v2.id
}
