#!/usr/bin/env bash
set -euo pipefail

TF_DIR="${1:-.}"
LOGDIR="./logs"
mkdir -p "$LOGDIR"

PROJECT_ID=""
REGION=""
ENV=""
CLUSTER_NAME=""

# ------------------------
# Terraform lifecycle
# ------------------------
echo "[INFO] Initializing Terraform..."
if terraform -chdir="$TF_DIR" init -input=false -no-color >"$LOGDIR/tf-init.log" 2>&1; then
  echo "✅ Terraform init successful."
else
  echo "❌ Terraform init failed. See $LOGDIR/tf-init.log for details."
  exit 1
fi
echo "--------------------------------------------------"
echo ""

echo "[INFO] Validating Terraform configuration..."
if terraform -chdir="$TF_DIR" validate -no-color >"$LOGDIR/tf-validate.log" 2>&1; then
  echo "✅ Terraform configuration is valid."
else
  echo "❌ Terraform validation failed. See $LOGDIR/tf-validate.log for details."
  exit 1
fi
echo "--------------------------------------------------"
echo ""

echo "[INFO] Running Terraform plan..."
if terraform -chdir="$TF_DIR" plan -no-color -out=tfplan >"$LOGDIR/tf-plan.log" 2>&1; then
  PLAN_SUMMARY=$(grep "^Plan:" "$LOGDIR/tf-plan.log" || true)
  echo "📋 $PLAN_SUMMARY"
else
  echo "❌ Terraform plan failed. See $LOGDIR/tf-plan.log for details."
  exit 1
fi
echo "--------------------------------------------------"
echo ""

# Check if plan has no changes and skip apply if so, but continue to bootstrap
if grep -q "No changes. Your infrastructure matches the configuration." "$LOGDIR/tf-plan.log"; then
  echo "✅ No changes detected in Terraform plan. Skipping apply."
  APPLY_NEEDED=0
else
  APPLY_NEEDED=1
fi

echo "[INFO] Extracting plan outputs..."
PLAN_JSON=$(terraform show -json tfplan)
PROJECT_ID=$(echo "$PLAN_JSON" | jq -r '.planned_values.outputs.project_id.value')
REGION=$(echo "$PLAN_JSON" | jq -r '.planned_values.outputs.region.value')
ENV=$(echo "$PLAN_JSON" | jq -r '.planned_values.outputs.environment.value')
CLUSTER_NAME=$(echo "$PLAN_JSON" | jq -r '.planned_values.outputs.gke_cluster_name.value')

echo ""
echo "══════════════════════════════════════════════════════════════"
echo "  🚀 MIGRATION CONTEXT"
echo "══════════════════════════════════════════════════════════════"
echo "  ⚠️  The infrastructure for this migration will be CREATED in:"
echo ""
echo "      Project ID   : $PROJECT_ID"
echo "      Region       : $REGION"
echo "      Environment  : $ENV"
echo "      Cluster Name : $CLUSTER_NAME"
echo "══════════════════════════════════════════════════════════════"
echo ""
read -rp "👉  Do you want to continue with this migration? (yes/no): " CONFIRM

CONFIRM=$(echo "$CONFIRM" | tr '[:upper:]' '[:lower:]')

if [[ "$CONFIRM" != "yes" && "$CONFIRM" != "y" ]]; then
  echo "[INFO] Aborting migration."
  exit 0
fi

if [[ "$APPLY_NEEDED" -eq 1 ]]; then
  echo "[INFO] Applying Terraform changes..."
  if terraform -chdir="$TF_DIR" apply "tfplan"; then
    echo "✅ Terraform apply successful."
  else
    echo "❌ Terraform apply failed."
    exit 1
  fi
  echo "--------------------------------------------------"
  echo ""

  echo "[INFO] Extracting final Terraform outputs..."
  PROJECT_ID=$(terraform -chdir="$TF_DIR" output -raw project_id)
  REGION=$(terraform -chdir="$TF_DIR" output -raw region)
  CLUSTER_NAME=$(terraform -chdir="$TF_DIR" output -raw gke_cluster_name)
  ENV=$(terraform -chdir="$TF_DIR" output -raw environment)
fi

echo "[INFO] Final values:"
echo "  PROJECT_ID   = $PROJECT_ID"
echo "  REGION       = $REGION"
echo "  CLUSTER_NAME = $CLUSTER_NAME"
echo "  ENV          = $ENV"

# Export outputs for use by parent script
echo "PROJECT_ID=\"$PROJECT_ID\"" > ./logs/terraform.env
echo "REGION=\"$REGION\"" >> ./logs/terraform.env
echo "CLUSTER_NAME=\"$CLUSTER_NAME\"" >> ./logs/terraform.env
echo "ENV=\"$ENV\"" >> ./logs/terraform.env

# Extract and export CloudSQL and Redis private IPs if available
if terraform -chdir="$TF_DIR" output -json | jq -e '.output "sql_instance_private_ip" {
' > /dev/null; then
  CLOUDSQL_PRIVATE_IP=$(terraform -chdir="$TF_DIR" output -raw output "sql_instance_private_ip" {
)
  echo "CLOUDSQL_PRIVATE_IP=\"$CLOUDSQL_PRIVATE_IP\"" >> ./logs/terraform.env
else
  echo "[WARNING] CloudSQL private IP output not found."
fi

if terraform -chdir="$TF_DIR" output -json | jq -e '.redis_instance_ip' > /dev/null; then
  REDIS_PRIVATE_IP=$(terraform -chdir="$TF_DIR" output -raw redis_instance_ip)
  echo "REDIS_PRIVATE_IP=\"$REDIS_PRIVATE_IP\"" >> ./logs/terraform.env
else
  echo "[WARNING] Redis private IP output not found."
fi