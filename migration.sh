#!/usr/bin/env bash
set -euo pipefail

TF_DIR="."
LOGDIR="./logs"
mkdir -p "$LOGDIR"
mkdir -p ./tmp

PROJECT_ID=""
REGION=""
ENV=""
CLUSTER_NAME=""

# ------------------------
# Function: Terraform lifecycle
# ------------------------
run_terraform() {
  bash ./scripts/terraform.sh "$TF_DIR"
}

# ------------------------
# Function: Cluster bootstrap
# ------------------------
run_bootstrap() {
  echo "[INFO] Bootstrapping cluster addons..."
  bash ./scripts/cluster-bootstrap.sh \
    --project-id "$PROJECT_ID" \
    --region "$REGION" \
    --cluster-name "$CLUSTER_NAME" \
    --env "$ENV"
}

# ------------------------
# Main
# ------------------------
# Run Terraform (delegated to terraform.sh)
run_terraform

# Load outputs for use in bootstrap
if [[ -f ./logs/terraform.env ]]; then
  # shellcheck source=/dev/null
  source ./logs/terraform.env
else
  echo "❌ Could not find ./logs/terraform.env with Terraform outputs."
  exit 1
fi

# Run bootstrap
run_bootstrap
