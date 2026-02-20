# -----------------------------------------------------------------------------
# Module: iam
# Description: Least-privilege IAM roles and policies for DevSecOps workloads
#              Compliant with NIST 800-53 AC-2, AC-3, AC-6 controls
# -----------------------------------------------------------------------------

# ─── ECS Task Execution Role ─────────────────────────────────────────────────
resource "aws_iam_role" "ecs_task_execution" {
  count = var.create_ecs_roles ? 1 : 0
  name  = "${var.environment}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution" {
  count      = var.create_ecs_roles ? 1 : 0
  role       = aws_iam_role.ecs_task_execution[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Allow ECS to pull from SSM Parameter Store (secrets)
resource "aws_iam_role_policy" "ecs_ssm_access" {
  count = var.create_ecs_roles ? 1 : 0
  name  = "${var.environment}-ecs-ssm-policy"
  role  = aws_iam_role.ecs_task_execution[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameters",
          "ssm:GetParameter",
          "secretsmanager:GetSecretValue",
          "kms:Decrypt"
        ]
        Resource = [
          "arn:aws:ssm:${var.aws_region}:${var.account_id}:parameter/${var.environment}/*",
          "arn:aws:secretsmanager:${var.aws_region}:${var.account_id}:secret:${var.environment}/*"
        ]
      }
    ]
  })
}

# ─── EC2 Instance Role (SSM + CloudWatch) ────────────────────────────────────
resource "aws_iam_role" "ec2_instance" {
  count = var.create_ec2_role ? 1 : 0
  name  = "${var.environment}-ec2-instance-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })

  tags = var.tags
}

resource "aws_iam_instance_profile" "ec2" {
  count = var.create_ec2_role ? 1 : 0
  name  = "${var.environment}-ec2-instance-profile"
  role  = aws_iam_role.ec2_instance[0].name
  tags  = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  count      = var.create_ec2_role ? 1 : 0
  role       = aws_iam_role.ec2_instance[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  count      = var.create_ec2_role ? 1 : 0
  role       = aws_iam_role.ec2_instance[0].name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# ─── CI/CD Role (assumed by Jenkins/GitHub Actions) ─────────────────────────
resource "aws_iam_role" "cicd" {
  count = var.create_cicd_role ? 1 : 0
  name  = "${var.environment}-cicd-deploy-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Action    = "sts:AssumeRole"
        Principal = { AWS = var.cicd_trusted_principal_arn }
        Condition = {
          StringEquals = {
            "sts:ExternalId" = var.cicd_external_id
          }
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "cicd_deploy" {
  count = var.create_cicd_role ? 1 : 0
  name  = "${var.environment}-cicd-deploy-policy"
  role  = aws_iam_role.cicd[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:UpdateService",
          "ecs:DescribeServices",
          "ecs:RegisterTaskDefinition",
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = var.aws_region
          }
        }
      }
    ]
  })
}
