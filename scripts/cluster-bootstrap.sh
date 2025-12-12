#!/usr/bin/env bash
set -euo pipefail

# ------------------------
# Pre-flight: check required binaries
# ------------------------
check_binaries() {
  for bin in gcloud kubectl helm; do
    if ! command -v "$bin" >/dev/null 2>&1; then
      echo "❌ Required binary '$bin' is not installed or not in PATH."
      exit 1
    fi
  done
}
check_binaries

# ------------------------
# Arg parsing
# ------------------------
ONLY="all"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project-id) PROJECT_ID="$2"; shift 2 ;;
    --region) CLUSTER_REGION="$2"; shift 2 ;;
    --cluster-name) CLUSTER_NAME="$2"; shift 2 ;;
    --env) ENV="$2"; shift 2 ;;
    --only) ONLY="$2"; shift 2 ;;
    *) echo "❌ Unknown argument: $1"; exit 1 ;;
  esac
done

# ------------------------
# Defaults
# ------------------------
ENV="${ENV:-qa}"
CLUSTER_NAME="${CLUSTER_NAME:-ruh-ai-$ENV-cluster}"
PROJECT_ID="${PROJECT_ID:-ruh-ai-qa}"
CLUSTER_REGION="${CLUSTER_REGION:-us-central1}"
ONLY="${ONLY:-all}"

# Namespaces (suffix with $ENV to avoid collisions)
ESO_NAMESPACE="external-secrets-operator-$ENV"
KAFKA_NAMESPACE="kafka-$ENV"
# Special cases for Kafka namespace based on environment
if [[ "$ENV" == "prod" ]]; then
  KAFKA_NAMESPACE="kafka-main"
# elif [[ "$ENV" == "dev" ]]; then
#   KAFKA_NAMESPACE="kafka"
# else
#   KAFKA_NAMESPACE="kafka-$ENV"
fi

SIGNOZ_NAMESPACE="signoz-$ENV"
INGRESS_NAMESPACE="ingress-nginx-$ENV"
RELOADER_NAMESPACE="reloader-$ENV"

echo "[INFO] Bootstrapping [$ENV] environment on cluster [$CLUSTER_NAME]..."
echo "[INFO] Project: $PROJECT_ID | Region: $CLUSTER_REGION | Only: $ONLY"
echo "--------------------------------------------------"

# ------------------------
# Pre-flight: ensure correct gcloud project & cluster context
# ------------------------
preflight_cluster_context() {
  echo "[INFO] Setting gcloud project to $PROJECT_ID"
  gcloud config set project "$PROJECT_ID" >/dev/null

  echo "[INFO] Fetching kubeconfig for cluster [$CLUSTER_NAME] in [$CLUSTER_REGION]..."
  gcloud container clusters get-credentials "$CLUSTER_NAME" \
    --region "$CLUSTER_REGION" \
    --project "$PROJECT_ID"
  CURRENT_CONTEXT=$(kubectl config current-context)
  echo "[INFO] Current kubectl context: $CURRENT_CONTEXT"

  EXPECTED_CONTEXT="gke_${PROJECT_ID}_${CLUSTER_REGION}_${CLUSTER_NAME}"
  if [[ "$CURRENT_CONTEXT" != "$EXPECTED_CONTEXT" ]]; then
    echo "❌ Current kubectl context ($CURRENT_CONTEXT) does not match expected ($EXPECTED_CONTEXT)."
    echo "   Please check your cluster credentials and try again."
    exit 1
  fi
}
preflight_cluster_context


# ------------------------
# Helm repo setup (once)
# ------------------------
setup_helm_repos() {
  echo "[INFO] Adding/updating Helm repos..."
  helm repo add external-secrets https://charts.external-secrets.io || true
  helm repo add bitnami https://charts.bitnami.com/bitnami || true
  helm repo add signoz https://charts.signoz.io || true
  helm repo add stakater https://stakater.github.io/stakater-charts || true
  helm repo update
  echo "✅ Helm repos updated."
  echo "--------------------------------------------------"
}
setup_helm_repos

# --------------------------------------------------
# Function: ESO (External Secrets Operator)
# --------------------------------------------------
bootstrap_eso() {
  echo "[INFO] Setting up External Secrets Operator (ESO)..."

  GCP_SA_NAME="eso-gcp-access-$ENV"
  K8S_SA_NAME="external-secrets-$ENV"

  # Check if GCP service account exists before creating
  if gcloud iam service-accounts list --project "$PROJECT_ID" --format="value(email)" | grep -q "^${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com$"; then
    echo "ℹ️  GCP service account ${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com already exists, skipping creation."
  else
    gcloud iam service-accounts create "$GCP_SA_NAME" --project "$PROJECT_ID" --display-name "External Secrets Operator GCP Access" --description "Service account for External Secrets Operator to access GCP Secrets"
    echo "✅ Created GCP service account ${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
  fi

  # Check if K8s service account exists before creating (namespace must exist)
  if kubectl get sa "$K8S_SA_NAME" -n "$ESO_NAMESPACE" >/dev/null 2>&1; then
    echo "ℹ️  K8s service account $K8S_SA_NAME already exists in $ESO_NAMESPACE, skipping creation."
  else
    echo "ℹ️  K8s service account $K8S_SA_NAME will be created by Helm if needed."
  fi

  # Idempotent Helm install/upgrade for ESO
  if helm status external-secrets-$ENV -n "$ESO_NAMESPACE" >/dev/null 2>&1; then
    echo "ℹ️  Helm release external-secrets-$ENV already exists in $ESO_NAMESPACE, upgrading..."
  else
    echo "ℹ️  Installing Helm release external-secrets-$ENV in $ESO_NAMESPACE..."
  fi
  helm upgrade --install external-secrets-$ENV external-secrets/external-secrets \
    -n "$ESO_NAMESPACE" \
    --create-namespace \
    --version 1.0.0 \
    --set serviceAccount.create=true \
    --set serviceAccount.name=$K8S_SA_NAME \
    --set "serviceAccount.annotations.iam\.gke\.io/gcp-service-account=${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

  gcloud iam service-accounts add-iam-policy-binding \
    "${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
    --role="roles/iam.workloadIdentityUser" \
    --member="serviceAccount:${PROJECT_ID}.svc.id.goog[${ESO_NAMESPACE}/${K8S_SA_NAME}]"

  # Grant Secret Manager access to the GCP service account
  echo "[INFO] Granting Secret Manager access to ${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com..."
  gcloud projects add-iam-policy-binding "$PROJECT_ID" \
    --member="serviceAccount:${GCP_SA_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
    --role="roles/secretmanager.secretAccessor"

  # Ensure all required variables are exported for envsubst
  export ENV PROJECT_ID CLUSTER_NAME CLUSTER_REGION K8S_SA_NAME ESO_NAMESPACE

  # Wait for the external-secrets webhook pod to be ready before applying ClusterSecretStore
  echo "[INFO] Waiting for external-secrets webhook pod to be ready..."
  for i in {1..30}; do
    READY=$(kubectl get pods -n "$ESO_NAMESPACE" -l "app.kubernetes.io/name=external-secrets-webhook" -o jsonpath="{.items[0].status.containerStatuses[0].ready}" 2>/dev/null || echo "false")
    if [[ "$READY" == "true" ]]; then
      echo "✅ Webhook pod is ready."
      break
    fi
    echo "⏳ Waiting for webhook pod... ($i/30)"
    sleep 5
  done

  envsubst < scripts/eso-clustersecretstore.yaml | kubectl apply -f -

  helm upgrade --install reloader stakater/reloader \
    --namespace "$RELOADER_NAMESPACE" \
    --create-namespace \
    --version 2.2.5

  echo "✅ ESO setup complete."
  echo "--------------------------------------------------"
}

# --------------------------------------------------
# Function: Kafka
# --------------------------------------------------
bootstrap_kafka() {
  echo "[INFO] Setting up Kafka..."

  # Determine Kafka release name based on environment
  # Use my-kafka for dev and prod, my-kafka-$ENV for others (qa, etc.)
  # if [[ "$ENV" == "dev" ]] || [[ "$ENV" == "prod" ]]; then
  #   KAFKA_RELEASE_NAME="my-kafka"
  # else
  #   KAFKA_RELEASE_NAME="my-kafka-$ENV"
  # fi
  KAFKA_RELEASE_NAME="my-kafka"
  helm upgrade --install $KAFKA_RELEASE_NAME bitnami/kafka \
    -n "$KAFKA_NAMESPACE" \
    --create-namespace \
    --version 32.4.3 \
    -f scripts/kafka-values.yaml

  echo "✅ Kafka setup complete."
  echo "--------------------------------------------------"
}

# --------------------------------------------------
# Function: Metrics Server
# --------------------------------------------------

# --------------------------------------------------
# Function: NGINX Ingress Controller
# --------------------------------------------------
bootstrap_ingress_nginx() {
  echo "[INFO] Setting up NGINX Ingress Controller..."

  # Add and update Helm repo for ingress-nginx
  helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx || true
  helm repo update

  # Create namespace if it doesn't exist
  if ! kubectl get namespace "$INGRESS_NAMESPACE" >/dev/null 2>&1; then
    kubectl create namespace "$INGRESS_NAMESPACE"
  else
    echo "ℹ️  Namespace $INGRESS_NAMESPACE already exists, skipping creation."
  fi

  # Reserve a regional static IP (for regional GKE clusters)
    gcloud compute addresses create nginx-ingress-ip \
      --region=us-central1

    # Get the IP address
    STATIC_IP=$(gcloud compute addresses describe nginx-ingress-ip \
      --region=us-central1 \
      --format='value(address)')

  # Install or upgrade ingress-nginx via Helm
  if helm status ingress-nginx -n "$INGRESS_NAMESPACE" >/dev/null 2>&1; then
    echo "ℹ️  Helm release ingress-nginx already exists in $INGRESS_NAMESPACE, upgrading..."
    helm upgrade ingress-nginx ingress-nginx/ingress-nginx \
      --namespace "$INGRESS_NAMESPACE" \
      --create-namespace \
      --version 4.14.0 \
      --set controller.service.type=LoadBalancer \
      --set controller.service.loadBalancerIP="$STATIC_IP"
  else
    echo "ℹ️  Installing Helm release ingress-nginx in $INGRESS_NAMESPACE..."
    helm install ingress-nginx ingress-nginx/ingress-nginx \
      --namespace "$INGRESS_NAMESPACE" \
      --create-namespace \
      --version 4.14.0 \
      --set controller.service.type=LoadBalancer \
      --set controller.service.loadBalancerIP="$STATIC_IP"
  fi

  echo "✅ NGINX Ingress Controller setup complete."
  echo "--------------------------------------------------"
}

# --------------------------------------------------
# Function: SigNoz
# --------------------------------------------------
bootstrap_signoz() {
  echo "[INFO] Setting up SigNoz..."

  # Set and export the main SigNoz release name for use in values files
  SIGNOZ_RELEASE_NAME="signoz-$ENV"
  export ENV PROJECT_ID CLUSTER_NAME CLUSTER_REGION SIGNOZ_NAMESPACE SIGNOZ_RELEASE_NAME

  # Preprocess values files with envsubst to substitute variables
  envsubst < scripts/signoz-values.yaml > ./tmp/signoz-values.yaml
  envsubst < scripts/signoz-infra-values.yaml > ./tmp/signoz-infra-values.yaml

  helm upgrade --install $SIGNOZ_RELEASE_NAME signoz/signoz \
    -n "$SIGNOZ_NAMESPACE" \
    --create-namespace \
    --version 0.99.0 \
    -f ./tmp/signoz-values.yaml

  helm upgrade --install signoz-infra-$ENV signoz/k8s-infra \
    -n "$SIGNOZ_NAMESPACE" \
    --version 0.15.0 \
    -f ./tmp/signoz-infra-values.yaml

  echo "✅ SigNoz setup complete."
  echo "--------------------------------------------------"
}

# --------------------------------------------------
# Function: Create Application Namespaces
# --------------------------------------------------
create_app_namespaces() {
  echo "[INFO] Creating application namespaces..."
  
  # Define the base namespace names
  APP_NAMESPACES=(
    "ruh-ai"
    "ruh-catalyst"
    "ruh-common"
    "ruh-sdr"
    "ruh-servers"
    "developer-ruh-ai"
    "voice-ruh-ai"
  )
  
  # Determine namespace suffix based on environment
  # Use "main" for prod, actual env name for dev/qa
  if [[ "$ENV" == "prod" ]]; then
    NS_SUFFIX="main"
  else
    NS_SUFFIX="$ENV"
  fi
  
  # Create each namespace with the appropriate suffix
  for NS_BASE in "${APP_NAMESPACES[@]}"; do
    NS_NAME="${NS_BASE}-${NS_SUFFIX}"
    if kubectl get namespace "$NS_NAME" >/dev/null 2>&1; then
      echo "ℹ️  Namespace $NS_NAME already exists, skipping creation."
    else
      kubectl create namespace "$NS_NAME"
      echo "✅ Created namespace: $NS_NAME"
    fi
  done
  
  echo "✅ Application namespaces setup complete."
  echo "--------------------------------------------------"
}

# ------------------------
# Main
# ------------------------
case "$ONLY" in
  all)
    create_app_namespaces
    bootstrap_eso
    bootstrap_kafka
    bootstrap_signoz
    bootstrap_ingress_nginx
    ;;
  eso) bootstrap_eso ;;
  kafka) bootstrap_kafka ;;
  signoz) bootstrap_signoz ;;
  ingress) bootstrap_ingress_nginx ;;
  namespaces) create_app_namespaces ;;
  *)
    echo "❌ Unknown component: $ONLY"
    exit 1
    ;;
esac

echo ""
echo "══════════════════════════════════════════════════════════════"
echo "✅  Bootstrap complete for [$ENV] environment."
echo "══════════════════════════════════════════════════════════════"