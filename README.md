# GCP Terraform Infrastructure - Multi-Environment Configuration

This repository contains Terraform configurations for deploying a complete GCP infrastructure stack including VPC, GKE, CloudSQL, Redis, GCS, Artifact Registry, and Pub/Sub across multiple environments.

## 🏗️ Infrastructure Components

- **VPC**: Custom network with public/private subnets and NAT gateway
- **GKE**: Kubernetes cluster with three independently configurable node pools (general, livekit, and embedding)
- **CloudSQL**: PostgreSQL database with backup and HA options
- **Redis**: In-memory cache with persistence options
- **GCS**: Google Cloud Storage bucket with CORS configuration and retention policies
- **Artifact Registry**: Docker container registry with 11 repositories for microservices
- **Pub/Sub**: Message queue for event-driven architecture (currently: gmail-notifications and mcp-deployment topics)
- **OIDC**: Workload Identity Federation for secure GitHub Actions authentication to GCP (no service account keys needed)

## 📁 Project Structure

```
.
├── main.tf                    # Root module configuration
├── variables.tf               # Variable definitions
├── terraform.tfvars           # Example values (commented out for reference)
├── outputs.tf                 # Output definitions
├── provider.tf                # Provider configuration
├── local-values.tf            # Local value definitions
├── modules/                   # Reusable Terraform modules
│   ├── vpc/                   # VPC module
│   ├── gke/                   # GKE module with 3 node pools
│   ├── cloudsql/              # CloudSQL module
│   ├── redis/                 # Redis module
│   ├── gcs/                   # Google Cloud Storage module
│   ├── artifact_registry/     # Artifact Registry module for Docker repositories
│   ├── pubsub/                # Pub/Sub module
│   └── oidc/                  # OIDC module for GitHub Actions authentication
└── environments/              # Environment-specific configurations
    ├── dev/                   # Development environment
    │   ├── backend-config.hcl
    │   └── dev.tfvars
    ├── qa/                    # QA environment
    │   ├── backend-config.hcl
    │   └── qa.tfvars
    └── prod/                  # Production environment
        ├── backend-config.hcl
        └── prod.tfvars
```

## 🚀 Node Pool Configuration

The GKE cluster is provisioned with three node pools, each with its own set of variables:

| Node Pool         | Variable Prefix         | Example Variable                |
|-------------------|------------------------|---------------------------------|
| General           | (no prefix)            | `machine_type`, `node_labels`   |
| Livekit           | `livekit_`             | `livekit_machine_type`, `livekit_node_labels` |
| Embedding         | `embedding_`           | `embedding_machine_type`, `embedding_node_labels` |

See the environment-specific `.tfvars` files in the `environments/` directory for configuration examples.

## 🚀 Available Environments

| Environment | File | Description |
|------------|------|-------------|
| **Development** | `environments/dev/dev.tfvars` | Cost-optimized, minimal resources, can scale to zero |
| **QA** | `environments/qa/qa.tfvars` | Testing environment, moderate resources |
| **Production** | `environments/prod/prod.tfvars` | Full HA, maximum reliability |

**Note:** The root `terraform.tfvars` file is commented out and serves as documentation/reference only. Always use environment-specific tfvars files from the `environments/` directory.

## 🔧 Prerequisites & Setup Guide

Before provisioning infrastructure with Terraform, ensure the following tools and configurations are installed and set up properly.

### 1️⃣ Install Terraform

Terraform is the IaC (Infrastructure as Code) tool we use to define and deploy resources.

**Linux / macOS**
```bash
wget https://releases.hashicorp.com/terraform/1.9.5/terraform_1.9.5_linux_amd64.zip
unzip terraform_1.9.5_linux_amd64.zip
sudo mv terraform /usr/local/bin/
terraform -version
```

**Windows**
Download Terraform from: [Terraform Releases](https://www.terraform.io/downloads.html)
Extract the zip and add the binary folder to your PATH.
Verify with:
```powershell
terraform -version
```

### 2️⃣ Install Google Cloud SDK (gcloud)

Terraform uses Google Cloud APIs via your authenticated account.

**Linux / macOS**
```bash
curl -O https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-491.0.0-linux-x86_64.tar.gz
tar -xvzf google-cloud-cli-491.0.0-linux-x86_64.tar.gz
./google-cloud-sdk/install.sh
exec -l $SHELL
gcloud version
```

**Windows**
Download from: [Google Cloud SDK Installer](https://cloud.google.com/sdk/docs/install)
Install with defaults.
Verify:
```powershell
gcloud version
```

### 3️⃣ Authenticate with Google Cloud

Login to GCP and set your default project:
```bash
gcloud auth login
gcloud config set project <PROJECT_ID>
# (Optional) Set default region/zone
# gcloud config set compute/region us-central1
# gcloud config set compute/zone us-central1-a
gcloud config list
```

### 4️⃣ Enable Required APIs

Terraform requires certain APIs to be enabled in GCP before provisioning.
You can enable them manually (once per project):
```bash
gcloud services enable \
  cloudresourcemanager.googleapis.com \
  iam.googleapis.com \
  serviceusage.googleapis.com \
  compute.googleapis.com \
  servicenetworking.googleapis.com \
  dns.googleapis.com \
  container.googleapis.com \
  sqladmin.googleapis.com \
  redis.googleapis.com \
  pubsub.googleapis.com \
  storage.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com \
  sts.googleapis.com \
  iamcredentials.googleapis.com \
  cloudresourcemanager.googleapis.com \
  secretmanager.googleapis.com \
  run.googleapis.com \
  artifactregistry.googleapis.com

```

### 5️⃣ Verify IAM Permissions

The account you authenticate with (`gcloud auth login`) must have at least:
- `roles/owner` (for quick testing) or
- Fine-grained roles:
  - `roles/compute.admin`
  - `roles/container.admin`
  - `roles/cloudsql.admin`
  - `roles/redis.admin`
  - `roles/pubsub.admin`
  - `roles/storage.admin`
  - `roles/iam.serviceAccountAdmin`
  - `roles/iam.serviceAccountUser`
  - `roles/servicenetworking.networksAdmin`

### 6️⃣ Clone Terraform Code

```bash
git clone <YOUR_REPO_URL>
cd gcp-migration
```

### 7️⃣ Initialize Terraform

```bash
# Initialize Terraform with environment-specific backend
# For Development
terraform init --backend-config=environments/dev/backend-config.hcl

# For QA
terraform init --backend-config=environments/qa/backend-config.hcl

# For Production
terraform init --backend-config=environments/prod/backend-config.hcl
```

---

**Required GCP APIs (summary):**
- Compute Engine API
- Kubernetes Engine API
- Cloud SQL Admin API
- Cloud Memorystore for Redis API
- Cloud Pub/Sub API
- Cloud Storage API
- Logging API
- Monitoring API
- IAM API
- Service Usage API
- DNS API
- Service Networking API
- Security Token Service API
- IAM Credentials API
- Cloud Run API
- Artifact Registry API

---

## 🔐 OIDC Configuration for GitHub Actions

The OIDC module enables secure, keyless authentication from GitHub Actions to GCP using Workload Identity Federation. This eliminates the need for long-lived service account keys.

### Features:
- **Workload Identity Pool**: Manages external identity federation
- **OIDC Provider**: Configured for GitHub Actions with token validation
- **Service Account**: Dedicated account for GitHub Actions workflows
- **IAM Roles**: Pre-configured with common CI/CD permissions:
  - `roles/container.developer` - Deploy to GKE
  - `roles/artifactregistry.writer` - Push container images
  - `roles/iam.workloadIdentityUser` - Impersonate service accounts
  - `roles/run.admin` - Deploy to Cloud Run
  - `roles/secretmanager.secretAccessor` - Access secrets

### Configuration:
The module requires minimal configuration:
```hcl
github_org = "your-github-org"  # Required: Your GitHub organization name
```

Optional overrides available in tfvars:
- `oidc_pool_id` - Custom pool ID (default: "github-pool")
- `oidc_provider_id` - Custom provider ID (default: "github-provider")
- `oidc_service_account_id` - Custom service account ID (default: "github-actions-sa")
- `oidc_service_account_roles` - Custom IAM roles list

### GitHub Actions Workflow Example:
```yaml
- uses: google-github-actions/auth@v2
  with:
    workload_identity_provider: ${{ vars.WIF_PROVIDER }}  # From terraform output
    service_account: ${{ vars.WIF_SERVICE_ACCOUNT }}      # From terraform output
```

### Importing Existing OIDC Resources:
If OIDC resources were created manually in GCP, import them using the commands in `OIDC_IMPORT_COMMANDS.md`.

## 📋 Pub/Sub Topics and Subscriptions

The current Pub/Sub configuration includes:
- **Topics**: `gmail-notifications`, `mcp-deployment`, `sql-backup-pubsub`
- **Subscriptions**:
  - `gmail-notifications-sub` (push, endpoint: https://trigger-api.ruh.ai/api/v1/webhooks/gmail, never expires)
  - `mcp-deployment-subscription` (default settings, never expires)

Container analysis topics/subscriptions are commented out in the current configuration.

## 📦 Google Cloud Storage (GCS) Configuration

The GCS module provides a storage bucket with the following features:
- **Multi-region location**: US multi-region for high availability
- **CORS configuration**: Configured for `*.ruh.ai` domains
- **Retention policy**: Configurable retention period (default: 7 days)
- **Access control**: Uniform bucket-level access
- **Public access**: Configured with allUsers having Storage Object Creator and Viewer roles
- **Versioning**: Disabled by default

## 🐳 Artifact Registry Configuration

The Artifact Registry module manages Docker repositories for all microservices:

### Repositories Created:
- **developer-ruh-ai**: Developer portal application
- **mcp-server**: MCP server application
- **mcp-server-deployment**: MCP server deployment configurations
- **ruh-ai**: Main RUH AI application
- **ruh-catalyst**: Catalyst service
- **ruh-cms**: Content Management System
- **ruh-common**: Common libraries and utilities
- **ruh-helm**: Helm charts repository
- **ruh-sdr**: SDR service
- **ruh-servers**: Backend servers
- **voice-ruh-ai**: Voice AI service

### Features:
- **Format**: Docker container images
- **Region**: Configurable per environment (default: us-central1)
- **Immutable Tags**: Configurable (disabled by default for flexibility)
- **Cleanup Policies**: Optional automatic cleanup of old images (disabled by default)
- **Labels**: Automatically tagged with environment and project labels

### Importing Existing Repositories:
If repositories already exist in GCP, import them using:
```bash
terraform init --backend-config=environments/dev/backend-config.hcl
terraform import --var-file=environments/dev/dev.tfvars 'module.artifact_registry.google_artifact_registry_repository.repositories["<repo-name>"]' projects/<project-id>/locations/<region>/repositories/<repo-name>
```

## 🏷️ Resource Tagging Strategy

All supported resources are automatically tagged with common tags from `local-values.tf`:
- **owners**: Project name (e.g., "ruh-ai")
- **environment**: Environment name (e.g., "dev", "qa", "prod")

Resources that support and use common tags:
- ✅ GKE Cluster (`resource_labels`)
- ✅ Cloud Storage Bucket (`labels`)
- ✅ Cloud SQL Instance (`user_labels`)
- ✅ Redis/Memorystore Instance (`labels`)

Note: VPC networks and subnets don't support labels in Google Cloud.

## 🔧 Deployment Scripts

The project includes automation scripts to simplify deployment:

### **scripts/terraform.sh**
Handles the complete Terraform lifecycle:
- Initializes with environment-specific backend
- Validates configuration
- Creates and shows plan
- Applies changes with confirmation
- Logs all operations to `./logs/`

Usage:
```bash
./scripts/terraform.sh . <environment>
# Example: ./scripts/terraform.sh . dev
```

### **migration.sh**
Complete infrastructure and application deployment:
- Runs terraform.sh for infrastructure
- Bootstraps cluster with required addons (ESO, Kafka, SigNoz, etc.)
- Can deploy microservices (if enabled)

Usage:
```bash
./migration.sh  # Will prompt for environment
```

## 📋 Quick Start

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd gke-vpc
   ```

2. **Update project configuration**:
   - Choose your environment: `dev`, `qa`, or `prod`
   - **IMPORTANT**: Review and update the corresponding file in `environments/<env>/<env>.tfvars`
   - Replace the GCP project ID with your actual project ID
   - Verify all environment-specific settings (instance sizes, node counts, etc.)
   - Adjust other variables as needed for your requirements

3. **Initialize Terraform with environment-specific backend**:
   ```bash
   # For development
   terraform init --backend-config=environments/dev/backend-config.hcl
   
   # For QA
   terraform init --backend-config=environments/qa/backend-config.hcl
   
   # For production
   terraform init --backend-config=environments/prod/backend-config.hcl
   ```

4. **Deploy infrastructure**:

   **Option A: Using automation scripts (Recommended)**
   ```bash
   # Using terraform.sh script (handles init, validate, plan, apply)
   ./scripts/terraform.sh . dev    # For development
   ./scripts/terraform.sh . qa     # For QA
   ./scripts/terraform.sh . prod   # For production

   # Using migration.sh (includes terraform + cluster bootstrap)
   ./migration.sh    # Will prompt for environment
   ```

   **Option B: Using bare Terraform commands**
   ```bash
   # For development
   terraform init --backend-config=environments/dev/backend-config.hcl
   terraform plan -var-file="environments/dev/dev.tfvars"
   terraform apply -var-file="environments/dev/dev.tfvars"

   # For QA
   terraform init --backend-config=environments/qa/backend-config.hcl
   terraform plan -var-file="environments/qa/qa.tfvars"
   terraform apply -var-file="environments/qa/qa.tfvars"

   # For production
   terraform init --backend-config=environments/prod/backend-config.hcl
   terraform plan -var-file="environments/prod/prod.tfvars"
   terraform apply -var-file="environments/prod/prod.tfvars"
   ```

## 🌍 Environment Management

You can manage multiple environments using either separate directories (recommended for simplicity) or Terraform workspaces.

### Option 1: Directory-Based (Recommended for Simplicity)

For complete isolation, create separate directories for each environment with their own complete set of files:

```bash
# Directory structure
infrastructure/
├── dev/
│   ├── main.tf                 # Complete copy of main configuration
│   ├── variables.tf            # Complete copy of variable definitions
│   ├── outputs.tf              # Complete copy of outputs
│   ├── provider.tf             # Provider configuration
│   ├── local-values.tf         # Local values
│   ├── terraform.tfvars        # Dev-specific values
│   ├── modules/                # Complete copy of modules
│   └── .terraform/             # Isolated state and providers
├── qa/
│   ├── main.tf                 # Complete copy of main configuration
│   ├── variables.tf            # Complete copy of variable definitions
│   ├── outputs.tf              # Complete copy of outputs
│   ├── provider.tf             # Provider configuration
│   ├── local-values.tf         # Local values
│   ├── terraform.tfvars        # QA-specific values
│   ├── modules/                # Complete copy of modules
│   └── .terraform/             # Isolated state and providers
└── prod/
    ├── main.tf                 # Complete copy of main configuration
    ├── variables.tf            # Complete copy of variable definitions
    ├── outputs.tf              # Complete copy of outputs
    ├── provider.tf             # Provider configuration
    ├── local-values.tf         # Local values
    ├── terraform.tfvars        # Prod-specific values
    ├── modules/                # Complete copy of modules
    └── .terraform/             # Isolated state and providers
```

**Setup commands for directory-based approach:**
```bash
# Create environment directories
mkdir -p infrastructure/{dev,qa,prod}

# Copy all files to dev environment
cp -r *.tf modules infrastructure/dev/
cp environments/dev/dev.tfvars infrastructure/dev/terraform.tfvars

# Copy all files to qa environment
cp -r *.tf modules infrastructure/qa/
cp environments/qa/qa.tfvars infrastructure/qa/terraform.tfvars

# Copy all files to prod environment
cp -r *.tf modules infrastructure/prod/
cp environments/prod/prod.tfvars infrastructure/prod/terraform.tfvars

# Initialize and apply in each directory independently
cd infrastructure/dev
terraform init  # No backend-config needed as each dir has its own backend
terraform plan
terraform apply

cd ../qa
terraform init  # No backend-config needed as each dir has its own backend
terraform plan
terraform apply

cd ../prod
terraform init  # No backend-config needed as each dir has its own backend
terraform plan
terraform apply
```

**Benefits of Directory-Based Approach:**
- Complete isolation between environments
- Can use different Terraform versions per environment
- Can modify code independently per environment if needed
- No risk of accidentally switching workspaces
- Clear separation of environment-specific files
- Each environment can evolve independently

**Considerations:**
- Code duplication across environments (can be managed with git branches or CI/CD)
- Need to apply changes to all environment directories
- More disk space usage
- Consider using a version control strategy to keep environments in sync

### Option 2: Using Terraform Workspaces

Workspaces provide isolated state files while sharing the same configuration code.
**Note:** While workspaces have several advantages (single codebase, isolated state, easy switching), they can be a bit complex to manage, especially for teams new to Terraform or when advanced state management is required.

```bash
# Initialize with backend config for the environment
terraform init --backend-config=environments/dev/backend-config.hcl

# Create and switch to development workspace
terraform workspace new dev
terraform workspace select dev
terraform apply -var-file="environments/dev/dev.tfvars"

# For QA workspace (reinitialize with QA backend)
terraform init --backend-config=environments/qa/backend-config.hcl -reconfigure
terraform workspace new qa
terraform workspace select qa
terraform apply -var-file="environments/qa/qa.tfvars"

# For production workspace (reinitialize with prod backend)
terraform init --backend-config=environments/prod/backend-config.hcl -reconfigure
terraform workspace new prod
terraform workspace select prod
terraform apply -var-file="environments/prod/prod.tfvars"

# List all workspaces
terraform workspace list

# Show current workspace
terraform workspace show

# Switch between workspaces
terraform workspace select dev
```

**Benefits of Workspaces:**
- Single codebase for all environments
- Isolated state files per workspace
- Easy switching between environments
- State stored as: `terraform.tfstate.d/<workspace>/terraform.tfstate`

### Current Backend Configuration

This project already uses remote GCS backend with environment-specific configurations:
- Each environment has its own `backend-config.hcl` file in `environments/<env>/`
- Backend configuration is applied during `terraform init` with `--backend-config` parameter
- State files are stored separately for each environment in GCS

See `provider.tf` for the backend configuration template and `environments/*/backend-config.hcl` for environment-specific settings.

## Key Differences Between Environments

### Development Environment
- **Cost Optimization**: Uses preemptible nodes, smaller instances, minimal resources
- **Accessibility**: Public IPs enabled for easier access
- **Protection**: Deletion protection disabled for easy cleanup
- **Scaling**: Can scale to zero nodes to save costs
- **Backups**: Disabled to reduce costs
- **High Availability**: Disabled (BASIC tier for Redis, ZONAL for CloudSQL)

### QA Environment
- **Testing-focused**: Balanced between cost and production-like setup
- **Security**: Mixed configuration for testing scenarios
- **Protection**: Deletion protection enabled
- **Scaling**: Moderate scaling limits
- **Backups**: Enabled with shorter retention
- **High Availability**: Enabled for testing HA scenarios

### Production Environment
- **Maximum Reliability**: Full HA configuration
- **Security**: Private IPs, encryption enabled
- **Protection**: Full deletion protection
- **Scaling**: Higher scaling limits
- **Backups**: Full backup strategy with longer retention
- **High Availability**: REGIONAL CloudSQL, STANDARD_HA Redis

## ⚠️ Pre-Deployment Checklist

Before deploying, **ALWAYS** review and update the environment-specific tfvars file:

### Critical Variables to Verify:
1. **gcp_project**: Must be your actual GCP project ID
2. **gcp_region**: Verify the deployment region
3. **environment**: Confirm it matches your intended environment
4. **Database credentials**: Use Secret Manager for production
5. **CIDR ranges**: Check for conflicts with existing networks
6. **Instance sizes**: Verify they match your requirements
7. **Node counts**: Ensure min/max values are appropriate
8. **Deletion protection**: Should be `true` for production
9. **Backup settings**: Verify retention and frequency
10. **bucket_name**: Must be globally unique for GCS

### Environment File Locations:
- Development: `environments/dev/dev.tfvars`
- QA: `environments/qa/qa.tfvars`
- Production: `environments/prod/prod.tfvars`

## Best Practices

1. **State Management**: Always use separate state files for each environment (workspaces handle this automatically)
2. **Secret Management**: Never commit passwords to version control. Use GCP Secret Manager
3. **Testing**: Always test changes in dev, then QA, before applying to production
4. **Backup**: Take snapshots before major changes in production
5. **Monitoring**: Set up monitoring and alerting for each environment

## Customization

To create a custom environment configuration:

1. Copy an existing `.tfvars` file
2. Modify the values according to your requirements
3. Save with a descriptive name (e.g., `qa.tfvars`, `demo.tfvars`)
4. Use with `terraform apply -var-file="environments/your-env.tfvars"`

## 🔐 Remote State Management

This project uses GCS backend for remote state management. The backend configuration is defined in:
- **Base configuration**: `provider.tf` (defines the backend type)
- **Environment-specific**: `environments/<env>/backend-config.hcl` (bucket, prefix, etc.)

Each environment maintains its own state file in GCS:
- Development: State stored as configured in `environments/dev/backend-config.hcl`
- QA: State stored as configured in `environments/qa/backend-config.hcl`
- Production: State stored as configured in `environments/prod/backend-config.hcl`

To initialize with the correct backend:
```bash
terraform init --backend-config=environments/<env>/backend-config.hcl
```

**Note**: Always use the environment-specific backend configuration to ensure state isolation between environments.