# terraform-aws-devsecops-modules

![Terraform](https://img.shields.io/badge/Terraform-1.6%2B-7B42BC?logo=terraform)
![AWS](https://img.shields.io/badge/AWS-Multi--Service-FF9900?logo=amazon-aws)
![License](https://img.shields.io/badge/license-MIT-blue)
![Maintained](https://img.shields.io/badge/Maintained-yes-green)

> **Production-grade, reusable Terraform modules for AWS DevSecOps infrastructure.**  
> Built to support secure, compliant, and repeatable cloud deployments across dev, staging, and production environments.  
> These modules reflect patterns used in federal and enterprise AWS environments aligned with **NIST 800-53**, **CMS ARS**, and **FISMA** controls.

---

## 📁 Repository Structure

```
terraform-aws-devsecops-modules/
├── modules/
│   ├── vpc/                  # VPC with public/private subnets, NACLs, Flow Logs
│   ├── ec2/                  # Hardened EC2 with SSM, IMDSv2, encrypted EBS
│   ├── ecs/                  # ECS Cluster + Task Definition + Service (Fargate)
│   ├── iam/                  # Least-privilege IAM roles and policies
│   ├── s3/                   # S3 with encryption, versioning, lifecycle policies
│   ├── security-group/       # Reusable security group rules
│   └── rds/                  # RDS with encryption, Multi-AZ, parameter groups
├── environments/
│   ├── dev/                  # Dev environment root module
│   ├── staging/              # Staging environment root module
│   └── prod/                 # Production environment root module
├── scripts/
│   └── validate.sh           # Pre-deploy validation and compliance checks
└── terragrunt.hcl            # Root Terragrunt configuration
```

---

## 🚀 Getting Started

### Prerequisites

| Tool        | Version   |
|-------------|-----------|
| Terraform   | >= 1.6.0  |
| Terragrunt  | >= 0.54.0 |
| AWS CLI     | >= 2.x    |
| Python      | >= 3.9    |

### Installation

```bash
# Clone the repository
git clone https://github.com/ajaykante/terraform-aws-devsecops-modules.git
cd terraform-aws-devsecops-modules

# Configure AWS credentials
aws configure
# OR use environment variables:
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"
```

---

## 🔧 Usage

### Option A — Use a specific module directly

```hcl
module "vpc" {
  source = "github.com/ajaykante/terraform-aws-devsecops-modules//modules/vpc"

  environment         = "prod"
  vpc_cidr            = "10.0.0.0/16"
  public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
  enable_flow_logs    = true
  flow_logs_bucket    = "my-vpc-flow-logs-bucket"

  tags = {
    Environment = "prod"
    Owner       = "devops-team"
    Compliance  = "NIST-800-53"
  }
}
```

### Option B — Deploy a full environment with Terragrunt

```bash
cd environments/dev

# Initialize
terragrunt init

# Preview changes
terragrunt plan

# Apply
terragrunt apply

# Destroy (non-prod only)
terragrunt destroy
```

### Option C — Deploy all environments

```bash
# From repo root — deploys all environments in dependency order
terragrunt run-all plan
terragrunt run-all apply
```

---

## 📦 Module Reference

### `modules/vpc`
Creates a production-grade VPC with:
- Public and private subnets across multiple AZs
- Internet Gateway + NAT Gateway
- VPC Flow Logs to S3
- Network ACLs with deny-by-default posture
- DNS resolution and hostnames enabled

| Input | Description | Default |
|-------|-------------|---------|
| `environment` | Environment name (dev/staging/prod) | required |
| `vpc_cidr` | CIDR block for the VPC | `10.0.0.0/16` |
| `public_subnet_cidrs` | List of public subnet CIDRs | required |
| `private_subnet_cidrs` | List of private subnet CIDRs | required |
| `enable_flow_logs` | Enable VPC Flow Logs | `true` |

---

### `modules/ec2`
Deploys hardened EC2 instances with:
- IMDSv2 enforced (prevents SSRF attacks)
- Encrypted EBS volumes (AES-256)
- SSM Agent enabled (no SSH keys needed)
- Security group with least-privilege rules
- CloudWatch agent pre-configured

| Input | Description | Default |
|-------|-------------|---------|
| `instance_type` | EC2 instance type | `t3.medium` |
| `ami_id` | AMI ID (use hardened AMI) | required |
| `subnet_id` | Subnet to deploy into | required |
| `enable_ssm` | Enable SSM Session Manager | `true` |
| `ebs_encrypted` | Encrypt root EBS volume | `true` |

---

### `modules/ecs`
Deploys an ECS Cluster with Fargate tasks:
- Cluster with Container Insights enabled
- Task definition with resource limits
- ECS Service with rolling deployment
- Auto-scaling based on CPU/memory
- Secrets pulled from SSM Parameter Store

---

### `modules/iam`
Creates least-privilege IAM resources:
- Roles with trust policies
- Inline and managed policies
- MFA enforcement for human roles
- Automated policy validation via `aws iam simulate-principal-policy`

---

### `modules/s3`
Secure S3 bucket with:
- AES-256 or KMS server-side encryption
- Versioning enabled
- MFA delete for production buckets
- Lifecycle rules (transition to Glacier after 90 days)
- Block all public access enforced
- Access logging to dedicated log bucket

---

## 🔐 Security & Compliance

All modules are designed to meet:

- ✅ **NIST 800-53** — Encryption, least privilege, audit logging, MFA
- ✅ **CMS ARS** — Federal healthcare cloud controls
- ✅ **FISMA** — Federal information security requirements
- ✅ **CIS AWS Benchmarks** — Hardened configurations
- ✅ **AWS Security Hub** — Compatible with Security Hub findings

### Pre-deploy compliance check

```bash
# Run validation script before any apply
chmod +x scripts/validate.sh
./scripts/validate.sh
```

---

## 🌍 Multi-Environment Strategy

```
environments/
├── dev/         → terraform.tfvars  (smaller instances, no Multi-AZ)
├── staging/     → terraform.tfvars  (mirrors prod sizing)
└── prod/        → terraform.tfvars  (Multi-AZ, enhanced monitoring, MFA delete)
```

Each environment inherits shared modules but overrides sizing, redundancy, and security posture via `terraform.tfvars`.

---

## 🧪 Testing

```bash
# Validate all module syntax
terraform validate ./modules/...

# Format check
terraform fmt -check -recursive

# Run compliance validation
./scripts/validate.sh
```

---

## 📋 Tagging Strategy

All resources are tagged consistently:

```hcl
tags = {
  Environment = "prod"
  Project     = "devsecops-platform"
  Owner       = "devops-team"
  CostCenter  = "engineering"
  Compliance  = "NIST-800-53"
  ManagedBy   = "terraform"
}
```

---

## 🤝 Contributing

1. Fork the repo
2. Create a feature branch: `git checkout -b feature/new-module`
3. Commit with conventional commits: `git commit -m "feat(vpc): add transit gateway support"`
4. Push and open a Pull Request

---

## 📄 License

MIT License — see [LICENSE](LICENSE)

---

> **Note:** Sensitive values (account IDs, ARNs, IP ranges) have been replaced with placeholders. This repo represents infrastructure patterns from real enterprise and federal AWS environments.
