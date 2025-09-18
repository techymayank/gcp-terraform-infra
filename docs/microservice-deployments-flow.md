# Microservice Deployments Script Flow

## Overview
The `scripts/microservice-deployments.sh` script automates the deployment of all microservices in the ruh-ai organization to either Google Kubernetes Engine (GKE) or Cloud Run, based on their workflow configuration.

## Prerequisites
- Required tools: `gh`, `jq`, `yq`, `docker`, `helm`, `gcloud`, `kubectl`
- Environment variables from Terraform: `PROJECT_ID`, `REGION`, `ENV`, `CLUSTER_NAME`
- Docker authentication to Google Artifact Registry
- GitHub CLI authentication for accessing ruh-ai repositories

## Main Flow

### 1. **Initialization**
- Sources `terraform.env` if running standalone with `ONLY_REPO` set
- Creates necessary directories: `./deployments` and `./logs`
- Authenticates Docker to Artifact Registry

### 2. **Repository Discovery**
- Uses GitHub CLI to list all repositories in the ruh-ai organization
- Filters out skipped repositories (gcp-migration-terraform, reusable-workflows-and-charts, proto-definitions, voice-ruh-proto-definitions)

### 3. **For Each Repository:**

#### a. **Clone/Update Repository**
- Clones repository if not present, or pulls latest changes
- Branch selection based on ENV:
  - `ENV=dev` → clones `dev` branch
  - `ENV=prod` → clones `main` branch

#### b. **Deployment Type Detection**
- Checks `.github/workflows/*.yml` files
- If workflow contains `cloudrun: true` → Cloud Run deployment
- If workflow contains `values_file` → GKE deployment
- If neither → skip repository

#### c. **Cloud Run Deployment Path**
1. **Extract Configuration** from workflow file:
   - Deploy name, region, port, memory, CPU, min instances
   - Artifact registry host and repository name

2. **Image Migration**:
   - Constructs source image path: `us-central1-docker.pkg.dev/arcadia-2-450608/{repo-name}/{service}:{branch}-{commit}`
   - Constructs destination image path: `us-central1-docker.pkg.dev/{PROJECT_ID}/{repo-name}/{service}:{branch}-{commit}`
   - Pulls source image if not locally available
   - Tags and pushes to destination registry

3. **Artifact Registry Setup**:
   - Creates repository in destination project if it doesn't exist
   - Repository location: `us-central1`

4. **Deploy to Cloud Run**:
   - Uses `gcloud run deploy` with extracted configuration
   - Sets `--allow-unauthenticated` flag
   - Deploys to specified region with resource limits

#### d. **GKE Deployment Path**
1. **Extract Configuration** from workflow file:
   - Namespace (with branch substitution)
   - Artifact registry details

2. **Image Migration**:
   - Same process as Cloud Run deployment

3. **Helm Deployment**:
   - Sets Kubernetes context to target cluster
   - Uses Helm chart from `tmp/charts/app`
   - Applies values files: `helm/values.yaml` and `helm/values.{branch}.yaml`
   - Creates namespace if needed
   - Logs output to `logs/helm-{repo}-{branch}.log`

## Environment-Based Behavior

### Development (ENV=dev)
- Clones and deploys only `dev` branches
- Deploys to development cluster/project

### Production (ENV=prod)
- Clones and deploys only `main` branches
- Deploys to production cluster/project

## Error Handling
- Continues processing other repositories if one fails
- Logs warnings for:
  - Missing branches
  - Failed image pulls/pushes
  - Missing configuration
  - Deployment failures
- Creates detailed logs for Helm deployments

## Output
- Progress messages for each step
- Success/warning messages for each deployment
- Final summary of all attempted deployments
- Helm deployment logs in `logs/` directory

## Usage

### Standalone (single repo):
```bash
ONLY_REPO=workflow-builder-app ENV=prod bash scripts/microservice-deployments.sh
```

### From migration.sh (all repos):
```bash
# Automatically sources terraform.env and processes all repos
bash migration.sh