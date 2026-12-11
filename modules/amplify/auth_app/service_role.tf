data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

resource "aws_iam_role" "auth_amplify_service_role" {
  name = "amplify-auth-service-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = [
            "amplify.amazonaws.com",
            "amplify.${data.aws_region.current.region}.amazonaws.com"
          ]
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
          ArnLike = {
            "aws:SourceArn" = "arn:aws:amplify:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:apps/*"
          }
        }
      }
    ]
  })

  tags = {
    Project = var.project
    Name    = "auth_amplify_service_role"
  }
}

resource "aws_iam_role_policy_attachment" "auth_amplify_ssr_policy_attachment" {
  role       = aws_iam_role.auth_amplify_service_role.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess-Amplify"
}

resource "aws_iam_policy" "auth_amplify_ssr_logging_policy" {
  name        = "AuthAmplifySSRLoggingPolicy"
  description = "Allows the Auth Amplify SSR app to push logs to CloudWatch"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "${aws_cloudwatch_log_group.auth_amplify_log_group.arn}:*"
      }
    ]
  })

  tags = {
    Project = var.project
    Name    = "auth_amplify_ssr_logging_policy"
  }
}

resource "aws_iam_role_policy_attachment" "auth_amplify_ssr_logging_attach" {
  role       = aws_iam_role.auth_amplify_service_role.name
  policy_arn = aws_iam_policy.auth_amplify_ssr_logging_policy.arn
}
