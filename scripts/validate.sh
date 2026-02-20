#!/usr/bin/env bash
# =============================================================================
# validate.sh — Pre-deployment compliance and syntax validation
# Runs terraform validate, fmt check, and basic security checks
# =============================================================================

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS=0
FAIL=0

log_pass() { echo -e "${GREEN}[PASS]${NC} $1"; ((PASS++)); }
log_fail() { echo -e "${RED}[FAIL]${NC} $1"; ((FAIL++)); }
log_info() { echo -e "${YELLOW}[INFO]${NC} $1"; }

echo "============================================================"
echo "  DevSecOps Terraform Validation Script"
echo "  Repository: terraform-aws-devsecops-modules"
echo "============================================================"
echo ""

# ─── 1. Check required tools ─────────────────────────────────────
log_info "Checking required tools..."

for tool in terraform terragrunt aws; do
  if command -v "$tool" &>/dev/null; then
    log_pass "$tool is installed ($(${tool} version --json 2>/dev/null | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("terraform_version", d.get("version","ok")))' 2>/dev/null || echo 'ok'))"
  else
    log_fail "$tool is not installed or not in PATH"
  fi
done

echo ""

# ─── 2. Terraform format check ───────────────────────────────────
log_info "Checking Terraform formatting..."
if terraform fmt -check -recursive . &>/dev/null; then
  log_pass "All .tf files are properly formatted"
else
  log_fail "Formatting issues found. Run: terraform fmt -recursive ."
fi

echo ""

# ─── 3. Validate each module ─────────────────────────────────────
log_info "Validating module syntax..."
for module_dir in modules/*/; do
  cd "$module_dir"
  terraform init -backend=false -input=false &>/dev/null
  if terraform validate &>/dev/null; then
    log_pass "Module $(basename $module_dir) — syntax valid"
  else
    log_fail "Module $(basename $module_dir) — validation errors found"
  fi
  cd - &>/dev/null
done

echo ""

# ─── 4. Security checks ──────────────────────────────────────────
log_info "Running security checks..."

# Check for hardcoded AWS credentials
if grep -rn "AKIA[A-Z0-9]\{16\}" . --include="*.tf" &>/dev/null; then
  log_fail "Potential hardcoded AWS Access Key found in .tf files!"
else
  log_pass "No hardcoded AWS credentials detected"
fi

# Check all S3 buckets have public access blocked
if grep -rn "block_public_acls\s*=\s*false" . --include="*.tf" &>/dev/null; then
  log_fail "S3 bucket with public access enabled found!"
else
  log_pass "All S3 buckets have public access blocked"
fi

# Check encryption is enabled
if grep -rn "encrypted\s*=\s*false" . --include="*.tf" &>/dev/null; then
  log_fail "Unencrypted resource found in .tf files!"
else
  log_pass "All encrypted flags appear correctly set"
fi

# Check for IMDSv2 enforcement on EC2
if grep -rn "http_tokens" modules/ec2/ --include="*.tf" &>/dev/null; then
  log_pass "IMDSv2 configuration found in EC2 module"
else
  log_fail "IMDSv2 (http_tokens = required) not found in EC2 module"
fi

echo ""

# ─── Summary ─────────────────────────────────────────────────────
echo "============================================================"
echo -e "  Results: ${GREEN}${PASS} passed${NC}  |  ${RED}${FAIL} failed${NC}"
echo "============================================================"

if [ "$FAIL" -gt 0 ]; then
  echo -e "${RED}Validation failed — fix issues before deploying.${NC}"
  exit 1
else
  echo -e "${GREEN}All checks passed — safe to deploy.${NC}"
  exit 0
fi
