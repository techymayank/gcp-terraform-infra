#!/usr/bin/env bash
set -uo pipefail
# Remove -e flag to prevent script from exiting on first error

# This script automates GKE image migration and Helm deployment for all ruh-ai org repos.
# It expects PROJECT_ID, REGION, ENV, CLUSTER_NAME to be set (sourced from migration.sh).

SRC_PROJECT="arcadia-2-450608"
# Use deployments-dev or deployments-main for clarity
DEPLOYMENTS_DIR="./deployments"
CHART_PATH="tmp/charts/app"
LOGDIR="logs"
mkdir -p "$DEPLOYMENTS_DIR"
mkdir -p "$LOGDIR"

# Use absolute path for deployment tracker
DEPLOYMENT_TRACKER="$(pwd)/$LOGDIR/deployment-tracker.txt"

# Initialize deployment tracker if it doesn't exist
if [[ ! -f "$DEPLOYMENT_TRACKER" ]]; then
  echo "# Deployment Tracker - $(date)" > "$DEPLOYMENT_TRACKER"
  echo "# Format: REPO TYPE(cloudrun/gke) SERVICE_NAME STATUS TIMESTAMP" >> "$DEPLOYMENT_TRACKER"
fi

# If running standalone (ONLY_REPO set), source terraform.env for required vars
if [[ -n "${ONLY_REPO:-}" && -f ./logs/terraform.env ]]; then
  # shellcheck source=/dev/null
  source ./logs/terraform.env
fi

SKIP_REPOS="gcp-migration-terraform reusable-workflows-and-charts proto-definitions voice-ruh-proto-definitions"
ONLY_REPO="${ONLY_REPO:-}"
FORCE_DEPLOY="${FORCE_DEPLOY:-false}"

check_tools() {
  for bin in gh jq yq docker helm gcloud; do
    if ! command -v "$bin" >/dev/null 2>&1; then
      echo "❌ Required binary '$bin' is not installed or not in PATH."
      exit 1
    fi
  done
}

docker_registry_login() {
  # Authenticate Docker to both source and destination registries
  echo "[INFO] Configuring Docker authentication for Artifact Registry..."
  
  # Configure for destination project
  if ! gcloud auth configure-docker us-central1-docker.pkg.dev --quiet > /dev/null 2>&1; then
    echo "❌ Failed to authenticate Docker to destination Artifact Registry."
    exit 1
  fi
  
  # Also configure for source project if we have access
  if gcloud config configurations list | grep -q "arcadia"; then
    echo "[INFO] Configuring Docker for source project (arcadia-2-450608)..."
    gcloud auth configure-docker us-central1-docker.pkg.dev --quiet --project="arcadia-2-450608" > /dev/null 2>&1 || true
  fi
}

discover_repos() {
  # Save repository list to a file for better handling
  local repo_list_file="$LOGDIR/repo-list.txt"
  echo "[INFO] Fetching repository list from GitHub..." >&2
  gh repo list ruh-ai --json name --jq '.[].name' --limit 200 > "$repo_list_file"
  
  # Return the file path
  echo "$repo_list_file"
}

clone_repo() {
  local repo="$1"
  local repo_dir="$DEPLOYMENTS_DIR/$repo"
  local branch_to_clone=""
  if [[ "${ENV}" == "dev" ]]; then
    branch_to_clone="dev"
  elif [[ "${ENV}" == "prod" ]]; then
    branch_to_clone="main"
  else
    branch_to_clone="dev"
  fi

  if [ ! -d "$repo_dir" ]; then
    echo "[INFO] Cloning $repo ($branch_to_clone only) into $repo_dir"
    gh repo clone "ruh-ai/$repo" "$repo_dir" -- --branch "$branch_to_clone" --single-branch || { echo "[WARN] Failed to clone $repo, skipping."; return 1; }
  else
    echo "[INFO] Repo $repo already cloned. Pulling latest changes for $branch_to_clone branch."
    cd "$repo_dir"
    git fetch origin "$branch_to_clone"
    if git show-ref --verify --quiet "refs/heads/$branch_to_clone"; then
      git checkout "$branch_to_clone"
      git pull origin "$branch_to_clone"
    elif git show-ref --verify --quiet "refs/remotes/origin/$branch_to_clone"; then
      git checkout -b "$branch_to_clone" "origin/$branch_to_clone"
    else
      echo "[WARN] Could not checkout branch $branch_to_clone in $repo. Deleting local repo and recloning."
      cd - >/dev/null
      rm -rf "$repo_dir"
      echo "[INFO] Recloning $repo ($branch_to_clone only) into $repo_dir"
      gh repo clone "ruh-ai/$repo" "$repo_dir" -- --branch "$branch_to_clone" --single-branch || { echo "[WARN] Failed to clone $repo, skipping."; return 1; }
      return 0
    fi
    # echo "[DEBUG] After checkout, recursive listing of .github/ and .github/workflows/:"
    # ls -lR .github/ || echo "[DEBUG] No .github/ directory found"
    # ls -lR .github/workflows/ || echo "[DEBUG] No .github/workflows/ directory found"
    cd - >/dev/null
  fi
  return 0
}

find_gke_workflow() {
  local repo_dir="$1"
  for wf in "$repo_dir"/.github/workflows/*.y*ml; do
    if [ -f "$wf" ] && grep -q "values_file" "$wf"; then
      echo "$wf"
      return 0
    fi
  done
  return 1
}

find_cloudrun_workflow() {
  local repo_dir="$1"
  for wf in "$repo_dir"/.github/workflows/*.y*ml; do
    if [ -f "$wf" ] && grep -q "cloudrun: *true" "$wf"; then
      echo "$wf"
      return 0
    fi
  done
  return 1
}

extract_cloudrun_config() {
  local workflow_file="$1"
  local var="$2"
  # Try yq v4+ syntax first
  local result
  result=$(yq e "$var" "$workflow_file" 2>/dev/null || true)
  if [[ -z "$result" || "$result" == "null" ]]; then
    # Try yq v3 syntax
    result=$(yq r "$workflow_file" "${var#.}" 2>/dev/null || true)
  fi
  echo "${result:-}"
}

extract_gke_config() {
  local workflow_file="$1"
  local var="$2"
  yq "$var" "$workflow_file" 2>/dev/null || echo ""
}

set_kube_context() {
  EXPECTED_CONTEXT="gke_${PROJECT_ID}_${REGION}_${CLUSTER_NAME}"
  CURRENT_CONTEXT=$(kubectl config current-context 2>/dev/null || echo "")
  if [[ "$CURRENT_CONTEXT" != "$EXPECTED_CONTEXT" ]]; then
    echo "[INFO] Setting kube context to $EXPECTED_CONTEXT"
    gcloud container clusters get-credentials "$CLUSTER_NAME" --region "$REGION" --project "$PROJECT_ID"
  fi
}

migrate_and_deploy() {
  local repo="$1"
  local repo_dir="$DEPLOYMENTS_DIR/$repo"

  # Check if already deployed (for idempotency) - do this BEFORE pushd
  if [[ "$FORCE_DEPLOY" != "true" ]]; then
    if is_already_deployed "$repo" "cloudrun"; then
      echo "[INFO] $repo already deployed to Cloud Run, skipping. (Use FORCE_DEPLOY=true to redeploy)"
      return 0
    fi
    if is_already_deployed "$repo" "gke"; then
      echo "[INFO] $repo already deployed to GKE, skipping. (Use FORCE_DEPLOY=true to redeploy)"
      return 0
    fi
  fi

  # Check if repo directory exists before pushd
  if [[ ! -d "$repo_dir" ]]; then
    echo "[ERROR] Repository directory $repo_dir does not exist. Please clone it first."
    return 1
  fi

  # Always operate from the repo directory for workflow file lookups
  pushd "$repo_dir" >/dev/null 2>&1 || { echo "[ERROR] Failed to enter $repo_dir"; return 1; }

  # --- CLOUD RUN DEPLOYMENT ---
  # Check for Cloud Run workflow
  CLOUDRUN_WORKFLOW_FILE=$(find_cloudrun_workflow ".")
  if [ -n "$CLOUDRUN_WORKFLOW_FILE" ]; then
    # Always use path relative to repo root after cd
    # Dynamically detect the actual workflow file (yaml or yml)
    # echo "[DEBUG] After clone, listing files in .github/workflows/:"
    # ls -l .github/workflows/ || echo "[DEBUG] No .github/workflows/ directory found"
    # echo "[DEBUG] --- Workflow file contents ---"
    # cat .github/workflows/* 2>/dev/null || echo "[DEBUG] No workflow files to cat"
    # echo "[DEBUG] --- End workflow file contents ---"
    WORKFLOW_BASENAME=""
    for wf in .github/workflows/*.y*ml; do
      if [ -f "$wf" ] && grep -q "cloudrun: *true" "$wf"; then
        WORKFLOW_BASENAME="$wf"
        break
      fi
    done
    if [[ -z "$WORKFLOW_BASENAME" ]]; then
      echo "[WARN] No Cloud Run workflow file found in .github/workflows/ for $repo"
      popd >/dev/null
      return 0
    fi
    # echo "[DEBUG] Listing files in .github/workflows/:"
    # ls -l .github/workflows/ || echo "[DEBUG] No .github/workflows/ directory found"
    # echo "[DEBUG] --- Workflow file content (first 30 lines) ---"
    # head -30 "$WORKFLOW_BASENAME" || cat "$WORKFLOW_BASENAME"
    # echo "[DEBUG] --- End workflow file content ---"
    # Extract Cloud Run config
    DEPLOY_NAME=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.deploy.with.deploy_name')
    REGION_CLOUDRUN=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.deploy.with.region')
    PORT=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.deploy.with.port')
    MEMORY=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.deploy.with.memory')
    CPU=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.deploy.with.cpu')
    MIN_INSTANCES=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.deploy.with.min_instances')

    # Replace GitHub Actions variables in deploy_name with actual values
    REPO_NAME_CLEAN="$repo"
    # Determine branch name based on ENV
    if [[ "${ENV}" == "dev" ]]; then
      BRANCH_NAME_CLEAN="dev"
    elif [[ "${ENV}" == "prod" ]]; then
      BRANCH_NAME_CLEAN="main"
    else
      BRANCH_NAME_CLEAN="main"
    fi
    DEPLOY_NAME_CLEAN=$(echo "$DEPLOY_NAME" | sed "s/\${{\s*github\.event\.repository\.name\s*}}/$REPO_NAME_CLEAN/g" | sed "s/\${{\s*github\.ref_name\s*}}/$BRANCH_NAME_CLEAN/g" | sed "s/\${GITHUB_REF_NAME}/$BRANCH_NAME_CLEAN/g")

    # echo "[DEBUG] Extracted deploy_name: '$DEPLOY_NAME' (cleaned: '$DEPLOY_NAME_CLEAN')"
    # echo "[DEBUG] Extracted region: '$REGION_CLOUDRUN'"
    # echo "[DEBUG] Extracted port: '$PORT'"
    # echo "[DEBUG] Extracted memory: '$MEMORY'"
    # echo "[DEBUG] Extracted cpu: '$CPU'"
    # echo "[DEBUG] Extracted min_instances: '$MIN_INSTANCES'"
    # Use REGION and PROJECT_ID from env
    # Use image after migration

    # For each environment/branch as before
    if [[ "${ENV}" == "dev" ]]; then
      ENV_BRANCHES=("dev")
    elif [[ "${ENV}" == "prod" ]]; then
      ENV_BRANCHES=("main")
    else
      ENV_BRANCHES=("dev" "main")
    fi

    for ENV_BRANCH in "${ENV_BRANCHES[@]}"; do
      echo "[INFO] Processing branch: $ENV_BRANCH (Cloud Run)"
      # We're already in the repo directory from pushd at line 141
      if ! git show-ref --verify --quiet "refs/heads/$ENV_BRANCH"; then
        echo "[WARN] Branch $ENV_BRANCH does not exist in $repo, skipping."
        continue
      fi

      # Find image tag as before
      COMMIT=$(gh api repos/ruh-ai/$repo/commits/$ENV_BRANCH --jq .sha 2>/dev/null || echo "")
      if [[ -z "$COMMIT" ]]; then
        echo "[WARN] Could not get latest commit for $repo/$ENV_BRANCH, skipping."
        continue
      fi

      TAG="${ENV_BRANCH}-${COMMIT:0:7}"
      ARTIFACT_REGISTRY_HOST=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.build.with.gcp_artifact_registry_host')
      GCP_REPOSITORY=$(extract_cloudrun_config "$WORKFLOW_BASENAME" '.jobs.build.with.gcp_repository')

      # echo "[DEBUG] Using workflow file: $WORKFLOW_BASENAME"
      # echo "[DEBUG] Current working directory: $(pwd)"
      # echo "[DEBUG] Absolute workflow file path: $(realpath "$WORKFLOW_BASENAME" 2>/dev/null || readlink -f "$WORKFLOW_BASENAME" 2>/dev/null || echo "$WORKFLOW_BASENAME")"
      # echo "[DEBUG] Extracted gcp_repository: '$GCP_REPOSITORY'"

      if [[ -z "$GCP_REPOSITORY" ]]; then
        echo "[ERROR] gcp_repository is missing in workflow for $repo. Skipping Cloud Run deployment for this repo."
        continue
      fi

      SRC_IMAGE="$ARTIFACT_REGISTRY_HOST/$SRC_PROJECT/$GCP_REPOSITORY/$repo:$TAG"
      DST_IMAGE="$ARTIFACT_REGISTRY_HOST/$PROJECT_ID/$GCP_REPOSITORY/$repo:$TAG"

      echo "[INFO] Attempting to migrate image: $SRC_IMAGE → $DST_IMAGE"
      
      # Try to pull the image with the latest commit tag
      IMAGE_FOUND=false
      if docker pull "$SRC_IMAGE" >/dev/null 2>&1; then
        IMAGE_FOUND=true
        echo "[INFO] Found and pulled image with tag: $TAG"
      else
        echo "[WARN] Image with latest commit tag not found. Searching for most recent available image..."
        
        # List available tags from the source registry and find the most recent one for this branch
        AVAILABLE_TAGS=$(gcloud artifacts docker images list \
          "$ARTIFACT_REGISTRY_HOST/$SRC_PROJECT/$GCP_REPOSITORY/$repo" \
          --include-tags --format="get(tags[])" 2>/dev/null | grep "^${ENV_BRANCH}-" | head -5)
        
        if [[ -n "$AVAILABLE_TAGS" ]]; then
          # Try each available tag until we find one that works
          for FALLBACK_TAG in $AVAILABLE_TAGS; do
            echo "[INFO] Trying fallback tag: $FALLBACK_TAG"
            FALLBACK_IMAGE="$ARTIFACT_REGISTRY_HOST/$SRC_PROJECT/$GCP_REPOSITORY/$repo:$FALLBACK_TAG"
            if docker pull "$FALLBACK_IMAGE" >/dev/null 2>&1; then
              echo "[INFO] Successfully pulled image with fallback tag: $FALLBACK_TAG"
              SRC_IMAGE="$FALLBACK_IMAGE"
              TAG="$FALLBACK_TAG"
              DST_IMAGE="$ARTIFACT_REGISTRY_HOST/$PROJECT_ID/$GCP_REPOSITORY/$repo:$TAG"
              IMAGE_FOUND=true
              break
            fi
          done
        fi
        
        if [[ "$IMAGE_FOUND" == "false" ]]; then
          echo "[WARN] No available image found for $repo/$ENV_BRANCH, skipping deployment."
          continue
        fi
      fi

      docker tag "$SRC_IMAGE" "$DST_IMAGE"

      # Ensure destination Artifact Registry repo exists before push
      DST_REPO_NAME="$GCP_REPOSITORY"
      DST_REPO_REGION="us-central1"
      DST_REPO_FULL="${DST_REPO_REGION}-docker.pkg.dev/$PROJECT_ID/$DST_REPO_NAME"

      if ! gcloud artifacts repositories describe "$DST_REPO_NAME" --location="$DST_REPO_REGION" --project="$PROJECT_ID" >/dev/null 2>&1; then
        echo "[INFO] Creating Artifact Registry repo $DST_REPO_NAME in $PROJECT_ID ($DST_REPO_REGION)"
        gcloud artifacts repositories create "$DST_REPO_NAME" \
          --repository-format=docker \
          --location="$DST_REPO_REGION" \
          --description="Docker repository for microservices" \
          --project="$PROJECT_ID"
      fi

      # Check if image already exists in destination registry
      if gcloud artifacts docker images list "$DST_REPO_FULL" --include-tags --format="get(name)" | grep -q "$DST_IMAGE"; then
        echo "[INFO] Destination image $DST_IMAGE already exists in registry, skipping push."
      else
        if ! docker push "$DST_IMAGE" > /dev/null; then
          echo "[WARN] Failed to push $DST_IMAGE, skipping deployment for $repo/$ENV_BRANCH."
          continue
        fi
      fi

      # Set gcloud project before deploying to Cloud Run
      echo "[INFO] Setting gcloud project to $PROJECT_ID"
      gcloud config set project "$PROJECT_ID" --quiet

      # Deploy to Cloud Run
      echo "[INFO] Deploying $repo to Cloud Run service: $DEPLOY_NAME_CLEAN, region: $REGION_CLOUDRUN, project: $PROJECT_ID"
      gcloud run deploy "$DEPLOY_NAME_CLEAN" \
        --image "$DST_IMAGE" \
        --region "$REGION_CLOUDRUN" \
        --platform managed \
        --allow-unauthenticated \
        --port "$PORT" \
        --memory "$MEMORY" \
        --cpu "$CPU" \
        --min-instances "$MIN_INSTANCES" \
        --project "$PROJECT_ID" \
        --quiet

      if [[ $? -ne 0 ]]; then
        echo "[WARN] Cloud Run deploy failed for $repo/$ENV_BRANCH"
        continue
      fi

      echo "[SUCCESS] $repo/$ENV_BRANCH deployed to Cloud Run successfully."
      # Track deployment (use absolute path)
      echo "$repo cloudrun $DEPLOY_NAME_CLEAN SUCCESS $(date -Iseconds)" >> "$DEPLOYMENT_TRACKER"
    done
    popd >/dev/null
    return 0
  fi
  
  # If no Cloud Run workflow found, continue to check for GKE
  popd >/dev/null

  # Determine which environment/branch to deploy based on ENV
  if [[ "${ENV}" == "dev" ]]; then
    ENV_BRANCHES=("dev")
  elif [[ "${ENV}" == "prod" ]]; then
    ENV_BRANCHES=("main")
  else
    ENV_BRANCHES=("dev" "main")
  fi

  for ENV_BRANCH in "${ENV_BRANCHES[@]}"; do
    echo "[INFO] Processing branch: $ENV_BRANCH (GKE)"
    cd "$repo_dir" || { echo "[ERROR] Failed to enter $repo_dir"; return 1; }
    # Branch is already checked out and updated in clone_repo, so skip redundant checkout here
    if ! git show-ref --verify --quiet "refs/heads/$ENV_BRANCH"; then
      echo "[WARN] Branch $ENV_BRANCH does not exist in $repo, skipping."
      cd - >/dev/null
      continue
    fi

    WORKFLOW_FILE=$(find_gke_workflow ".")
    if [ -z "$WORKFLOW_FILE" ]; then
      echo "[INFO] No GKE workflow found for $repo, checking next repository."
      cd - >/dev/null
      return 0
    fi

    NAMESPACE_TEMPLATE=$(extract_gke_config "$WORKFLOW_FILE" '.jobs.deploy.with.namespace')
    GCP_REPOSITORY=$(extract_gke_config "$WORKFLOW_FILE" '.jobs.build.with.gcp_repository')
    ARTIFACT_REGISTRY_HOST=$(extract_gke_config "$WORKFLOW_FILE" '.jobs.build.with.gcp_artifact_registry_host')

    # Replace ${{ github.ref_name }} or similar with the actual branch name
    NAMESPACE=$(echo "$NAMESPACE_TEMPLATE" | sed "s/\${{\s*github\.ref_name\s*}}/$ENV_BRANCH/g" | sed "s/\${GITHUB_REF_NAME}/$ENV_BRANCH/g")

    if [[ -z "$NAMESPACE" || -z "$GCP_REPOSITORY" ]]; then
      echo "[WARN] Missing GKE config in workflow for $repo on branch $ENV_BRANCH, skipping."
      cd - >/dev/null
      continue
    fi

    COMMIT=$(gh api repos/ruh-ai/$repo/commits/$ENV_BRANCH --jq .sha 2>/dev/null || echo "")
    if [[ -z "$COMMIT" ]]; then
      echo "[WARN] Could not get latest commit for $repo/$ENV_BRANCH, skipping."
      cd - >/dev/null
      continue
    fi

    TAG="${ENV_BRANCH}-${COMMIT:0:7}"
    SRC_IMAGE="$ARTIFACT_REGISTRY_HOST/$SRC_PROJECT/$GCP_REPOSITORY/$repo:$TAG"
    DST_IMAGE="$ARTIFACT_REGISTRY_HOST/$PROJECT_ID/$GCP_REPOSITORY/$repo:$TAG"

    echo "[INFO] Attempting to migrate image: $SRC_IMAGE → $DST_IMAGE"
    
    # Try to pull the image with the latest commit tag
    IMAGE_FOUND=false
    if docker pull "$SRC_IMAGE" >/dev/null 2>&1; then
      IMAGE_FOUND=true
      echo "[INFO] Found and pulled image with tag: $TAG"
    else
      echo "[WARN] Image with latest commit tag not found. Searching for most recent available image..."
      
      # List available tags from the source registry and find the most recent one for this branch
      AVAILABLE_TAGS=$(gcloud artifacts docker images list \
        "$ARTIFACT_REGISTRY_HOST/$SRC_PROJECT/$GCP_REPOSITORY/$repo" \
        --include-tags --format="get(tags[])" 2>/dev/null | grep "^${ENV_BRANCH}-" | head -5)
      
      if [[ -n "$AVAILABLE_TAGS" ]]; then
        # Try each available tag until we find one that works
        for FALLBACK_TAG in $AVAILABLE_TAGS; do
          echo "[INFO] Trying fallback tag: $FALLBACK_TAG"
          FALLBACK_IMAGE="$ARTIFACT_REGISTRY_HOST/$SRC_PROJECT/$GCP_REPOSITORY/$repo:$FALLBACK_TAG"
          if docker pull "$FALLBACK_IMAGE" >/dev/null 2>&1; then
            echo "[INFO] Successfully pulled image with fallback tag: $FALLBACK_TAG"
            SRC_IMAGE="$FALLBACK_IMAGE"
            TAG="$FALLBACK_TAG"
            DST_IMAGE="$ARTIFACT_REGISTRY_HOST/$PROJECT_ID/$GCP_REPOSITORY/$repo:$TAG"
            IMAGE_FOUND=true
            break
          fi
        done
      fi
      
      if [[ "$IMAGE_FOUND" == "false" ]]; then
        echo "[WARN] No available image found for $repo/$ENV_BRANCH, skipping deployment."
        cd - >/dev/null
        continue
      fi
    fi

    docker tag "$SRC_IMAGE" "$DST_IMAGE"

    # Ensure destination Artifact Registry repo exists before push
    DST_REPO_NAME="$GCP_REPOSITORY"
    # Always use us-central1 as the region for destination repo
    DST_REPO_REGION="us-central1"
    DST_REPO_FULL="${DST_REPO_REGION}-docker.pkg.dev/$PROJECT_ID/$DST_REPO_NAME"

    # Check if repo exists in destination project
    if ! gcloud artifacts repositories describe "$DST_REPO_NAME" --location="$DST_REPO_REGION" --project="$PROJECT_ID" >/dev/null 2>&1; then
      echo "[INFO] Creating Artifact Registry repo $DST_REPO_NAME in $PROJECT_ID ($DST_REPO_REGION)"
      gcloud artifacts repositories create "$DST_REPO_NAME" \
        --repository-format=docker \
        --location="$DST_REPO_REGION" \
        --description="Docker repository for Ruh-AI microservices" \
        --project="$PROJECT_ID"
    fi

    # Check if image already exists in destination registry
    if gcloud artifacts docker images list "$DST_REPO_FULL" --include-tags --format="get(name)" | grep -q "$DST_IMAGE"; then
      echo "[INFO] Destination image $DST_IMAGE already exists in registry, skipping push."
    else
      if ! docker push "$DST_IMAGE" > /dev/null; then
        echo "[WARN] Failed to push $DST_IMAGE, skipping deployment for $repo/$ENV_BRANCH."
        cd - >/dev/null
        continue
      fi
    fi

    VALUES1="helm/values.yaml"
    VALUES2="helm/values.$ENV_BRANCH.yaml"
    if [[ ! -f "$VALUES1" || ! -f "$VALUES2" ]]; then
      echo "[WARN] Missing values files for $repo/$ENV_BRANCH, skipping Helm deploy."
      cd - >/dev/null
      continue
    fi

    set_kube_context

    # Ensure logs directory exists before writing
    mkdir -p "../../$LOGDIR"

    # Use correct relative path for Helm chart from inside repo dir
    CHART_PATH_REPO="../../tmp/charts/app"

    echo "[INFO] Deploying $repo to cluster: $CLUSTER_NAME, namespace: $NAMESPACE"
    helm upgrade --install "$repo" "$CHART_PATH_REPO" \
      --namespace="$NAMESPACE" \
      --create-namespace \
      -f "$VALUES1" \
      -f "$VALUES2" \
      --set image.name="$DST_IMAGE" \
      --set name="$repo" \
      --set externalSecret.gcpSecretName="$repo-$ENV_BRANCH" \
      | tee "../../$LOGDIR/helm-$repo-$ENV_BRANCH.log"

    if [[ "${PIPESTATUS[0]}" -ne 0 ]]; then
      echo "[WARN] Helm deploy failed for $repo/$ENV_BRANCH, see $LOGDIR/helm-$repo-$ENV_BRANCH.log"
      cd - >/dev/null
      continue
    fi

    echo "[SUCCESS] $repo/$ENV_BRANCH deployed successfully."
    # Track deployment (use absolute path)
    echo "$repo gke $NAMESPACE SUCCESS $(date -Iseconds)" >> "$DEPLOYMENT_TRACKER"
    cd - >/dev/null
  done
}

# Function to check if a service is already deployed
is_already_deployed() {
  local repo="$1"
  local deploy_type="$2"
  if [[ -f "$DEPLOYMENT_TRACKER" ]]; then
    grep -q "^$repo $deploy_type .* SUCCESS" "$DEPLOYMENT_TRACKER"
    return $?
  fi
  return 1
}

main() {
  check_tools
  
  # Get repository list file
  REPO_LIST_FILE=$(discover_repos)
  
  # Count repositories
  REPO_COUNT=$(wc -l < "$REPO_LIST_FILE")
  echo "[INFO] Found $REPO_COUNT repositories to process."
  
  # Read repositories into array
  mapfile -t REPOS < "$REPO_LIST_FILE"
  
  # Process each repository
  local processed=0
  local skipped=0
  local failed=0
  
  for REPO in "${REPOS[@]}"; do
    # Skip empty lines
    [[ -z "$REPO" ]] && continue
    
    if [[ -n "$ONLY_REPO" && "$REPO" != "$ONLY_REPO" ]]; then
      continue
    fi
    
    if [[ " $SKIP_REPOS " =~ " $REPO " ]]; then
      echo "[INFO] Skipping repo $REPO (in skip list)."
      ((skipped++))
      continue
    fi
    
    echo "--------------------------------------------------"
    echo "[INFO] Processing repo: $REPO ($(( processed + skipped + failed + 1 ))/$REPO_COUNT)"
    
    if ! clone_repo "$REPO"; then
      ((failed++))
      continue
    fi
    
    # Call migrate_and_deploy and capture its return status
    migrate_and_deploy "$REPO"
    local deploy_status=$?
    
    if [[ $deploy_status -eq 0 ]]; then
      ((processed++))
    else
      ((failed++))
    fi
  done
  
  echo "--------------------------------------------------"
  echo "📊 Processing Summary:"
  echo "  Total repositories: $REPO_COUNT"
  echo "  Processed: $processed"
  echo "  Skipped: $skipped"
  echo "  Failed: $failed"
  echo "--------------------------------------------------"
  echo "✅ All deployments attempted. Check logs for details."
  
  # Show deployment summary
  if [[ -f "$DEPLOYMENT_TRACKER" ]]; then
    echo ""
    echo "📊 Deployment Summary:"
    echo "--------------------------------------------------"
    
    # Count deployments
    CLOUDRUN_COUNT=$(grep "cloudrun.*SUCCESS" "$DEPLOYMENT_TRACKER" | wc -l)
    GKE_COUNT=$(grep "gke.*SUCCESS" "$DEPLOYMENT_TRACKER" | wc -l)
    
    echo "Cloud Run deployments: $CLOUDRUN_COUNT"
    echo "GKE deployments: $GKE_COUNT"
    echo ""
    
    # Show recent deployments
    echo "Recent deployments:"
    grep "SUCCESS" "$DEPLOYMENT_TRACKER" | tail -10 | while read -r line; do
      repo=$(echo "$line" | awk '{print $1}')
      type=$(echo "$line" | awk '{print $2}')
      service=$(echo "$line" | awk '{print $3}')
      echo "  ✅ $repo → $type ($service)"
    done
    echo "--------------------------------------------------"
    echo "Full deployment details saved to: $DEPLOYMENT_TRACKER"
    
    # Generate clean deployment report
    REPORT_FILE="$LOGDIR/deployment-report-$(date +%Y%m%d-%H%M%S).txt"
    {
      echo "Deployment Report - $(date)"
      echo "Environment: $ENV"
      echo "Project: $PROJECT_ID"
      echo "Region: $REGION"
      echo ""
      echo "Cloud Run Services ($CLOUDRUN_COUNT):"
      grep "cloudrun.*SUCCESS" "$DEPLOYMENT_TRACKER" | while read -r line; do
        repo=$(echo "$line" | awk '{print $1}')
        service=$(echo "$line" | awk '{print $3}')
        echo "  - $repo: https://$service-*.run.app"
      done
      echo ""
      echo "GKE Services ($GKE_COUNT):"
      grep "gke.*SUCCESS" "$DEPLOYMENT_TRACKER" | while read -r line; do
        repo=$(echo "$line" | awk '{print $1}')
        namespace=$(echo "$line" | awk '{print $3}')
        echo "  - $repo (namespace: $namespace)"
      done
    } > "$REPORT_FILE"
    
    echo "📄 Deployment report saved to: $REPORT_FILE"
  fi
}

# Trap errors but don't exit
trap 'echo "[ERROR] Command failed at line $LINENO"' ERR

docker_registry_login

main "$@"