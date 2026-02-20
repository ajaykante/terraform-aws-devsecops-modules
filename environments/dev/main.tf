# -----------------------------------------------------------------------------
# Environment: dev
# Description: Development environment — uses shared modules with dev sizing
# -----------------------------------------------------------------------------

module "vpc" {
  source = "../../modules/vpc"

  environment          = "dev"
  vpc_cidr             = "10.10.0.0/16"
  public_subnet_cidrs  = ["10.10.1.0/24", "10.10.2.0/24"]
  private_subnet_cidrs = ["10.10.10.0/24", "10.10.11.0/24"]
  enable_nat_gateway   = true
  enable_flow_logs     = true

  tags = local.common_tags
}

module "iam" {
  source = "../../modules/iam"

  environment    = "dev"
  aws_region     = var.aws_region
  account_id     = var.account_id
  create_ecs_roles   = true
  create_ec2_role    = true
  create_cicd_role   = false

  tags = local.common_tags
}

module "s3_artifacts" {
  source = "../../modules/s3"

  bucket_name       = "artifacts-dev-${var.account_id}"
  enable_versioning = true
  force_destroy     = true # Allow destroy in dev only

  lifecycle_rules = [
    {
      id              = "archive-old-artifacts"
      transition_days = 30
      storage_class   = "GLACIER"
      expiration_days = 90
    }
  ]

  tags = local.common_tags
}

locals {
  common_tags = {
    Environment = "dev"
    ManagedBy   = "terraform"
    Project     = "devsecops-platform"
    Compliance  = "NIST-800-53"
  }
}
