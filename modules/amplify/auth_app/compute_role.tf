resource "aws_iam_role" "auth_amplify_compute_role" {
  name = "amplify-auth-compute-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = [
            "amplify.amazonaws.com",
            "lambda.amazonaws.com"
          ]
        }
      }
    ]
  })

  tags = {
    Project = var.project
    Name    = "auth_amplify_compute_role"
  }
}
