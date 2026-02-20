# -----------------------------------------------------------------------------
# Root Terragrunt Configuration
# Shared remote state, provider, and tagging configuration
# -----------------------------------------------------------------------------

locals {
  # Parse environment from directory path
  env_vars    = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  environment = local.env_vars.locals.environment
  aws_region  = local.env_vars.locals.aws_region
  account_id  = local.env_vars.locals.account_id
}

# Remote state configuration — S3 backend with DynamoDB locking
remote_state {
  backend = "s3"
  config = {
    bucket         = "tfstate-${local.account_id}-${local.environment}"
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = local.aws_region
    encrypt        = true
    dynamodb_table = "terraform-locks-${local.environment}"
    kms_key_id     = "alias/terraform-state-key"

    # Access logging for state bucket
    accesslogging_bucket_name = "tfstate-access-logs-${local.account_id}"
  }
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

# Generate AWS provider block for all child modules
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = "${local.aws_region}"

  default_tags {
    tags = {
      Environment = "${local.environment}"
      ManagedBy   = "terraform"
      Compliance  = "NIST-800-53"
      Repository  = "terraform-aws-devsecops-modules"
    }
  }
}
EOF
}

# Shared inputs passed to all child modules
inputs = {
  environment = local.environment
  aws_region  = local.aws_region
}
