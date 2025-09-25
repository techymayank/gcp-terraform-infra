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
# Function: Source Terraform outputs
# ------------------------
source_terraform_env() {
  if [[ -f ./logs/terraform.env ]]; then
    # shellcheck source=/dev/null
    source ./logs/terraform.env
    # Export variables so child processes can access them
    export PROJECT_ID
    export REGION
    export ENV
    export CLUSTER_NAME
  else
    echo "❌ Could not find ./logs/terraform.env with Terraform outputs."
    exit 1
  fi
}

# ------------------------
# Function: Deploy all GKE/Cloud Run microservices
# ------------------------
run_microservice_deploy() {
  echo "[INFO] Deploying all microservices (GKE/Cloud Run)..."
  bash ./scripts/microservice-deployments.sh
}

# ------------------------
# Main
# ------------------------

# Run Terraform (delegated to terraform.sh)
run_terraform

# Load outputs for use in bootstrap
source_terraform_env

# Run bootstrap
run_bootstrap

# Deploy all microservices
# run_microservice_deploy
