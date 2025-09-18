# GCP Terraform Infrastructure - Multi-Environment Configuration

This repository contains Terraform configurations for deploying a complete GCP infrastructure stack including VPC, GKE, CloudSQL, Redis, and Pub/Sub across multiple environments.

## 🏗️ Infrastructure Components

- **VPC**: Custom network with public/private subnets and NAT gateway
- **GKE**: Kubernetes cluster with two independently configurable node pools (general and livekit)
- **CloudSQL**: PostgreSQL database with backup and HA options
- **Redis**: In-memory cache with persistence options
- **Pub/Sub**: Message queue for event-driven architecture (currently: gmail-notifications and mcp-deployment topics)

## 📁 Project Structure

```
.
├── main.tf                    # Root module configuration
├── variables.tf               # Variable definitions
├── terraform.tfvars           # Production environment values
├── outputs.tf                 # Output definitions
├── provider.tf                # Provider configuration
├── local-values.tf            # Local value definitions
├── modules/                   # Reusable Terraform modules
│   ├── vpc/                   # VPC module
│   ├── gke/                   # GKE module
│   ├── cloudsql/              # CloudSQL module
│   ├── redis/                 # Redis module
│   └── pubsub/                # Pub/Sub module
└── environments/              # Environment-specific configurations
    ├── dev.tfvars             # Development environment
    └── staging.tfvars         # Staging environment
```

## 🚀 Node Pool Configuration

The GKE cluster is provisioned with two node pools, each with its own set of variables in `terraform.tfvars`:

| Node Pool         | Variable Prefix         | Example Variable                |
|-------------------|------------------------|---------------------------------|
| General           | (no prefix)            | `machine_type`, `node_labels`   |
| Livekit           | `livekit_`             | `livekit_machine_type`, `livekit_node_labels` |

See the `terraform.tfvars` file for a side-by-side structure and comments.

## 🚀 Available Environments

| Environment | File | Description |
|------------|------|-------------|
| **Development** | `environments/dev.tfvars` | Cost-optimized, minimal resources, can scale to zero |
| **Staging** | `environments/staging.tfvars` | Production-like, moderate resources |
| **Production** | `terraform.tfvars` | Full HA, maximum reliability |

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
  logging.googleapis.com \
  monitoring.googleapis.com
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
  - `roles/iam.serviceAccountAdmin`
  - `roles/iam.serviceAccountUser`

### 6️⃣ Clone Terraform Code

```bash
git clone <YOUR_REPO_URL>
cd gcp-migration
```

### 7️⃣ Initialize Terraform

```bash
terraform init
terraform plan
terraform apply
```

---

**Required GCP APIs (summary):**
- Compute Engine API
- Kubernetes Engine API
- Cloud SQL Admin API
- Cloud Memorystore for Redis API
- Cloud Pub/Sub API
- Logging API
- Monitoring API
- IAM API
- Service Usage API
- DNS API
- Service Networking API

---

## 📋 Pub/Sub Topics and Subscriptions

The current Pub/Sub configuration includes:
- **Topics**: `gmail-notifications`, `mcp-deployment`, `sql-backup-pubsub`
- **Subscriptions**:
  - `gmail-notifications-sub` (push, endpoint: https://trigger-api.ruh.ai/api/v1/webhooks/gmail, never expires)
  - `mcp-deployment-subscription` (default settings, never expires)

Container analysis topics/subscriptions are commented out in the current configuration.

## 📋 Quick Start

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd gke-vpc
   ```

2. **Update project configuration**:
   - Edit `terraform.tfvars` (or environment-specific file)
   - Replace `"exmaple"` with your actual GCP project ID
   - Adjust other variables as needed

3. **Initialize Terraform**:
   ```bash
   terraform init
   ```

4. **Deploy infrastructure**:
   ```bash
   # For production
   terraform plan
   terraform apply

   # For other environments
   terraform plan -var-file="environments/dev.tfvars"
   terraform apply -var-file="environments/dev.tfvars"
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
├── staging/
│   ├── main.tf                 # Complete copy of main configuration
│   ├── variables.tf            # Complete copy of variable definitions
│   ├── outputs.tf              # Complete copy of outputs
│   ├── provider.tf             # Provider configuration
│   ├── local-values.tf         # Local values
│   ├── terraform.tfvars        # Staging-specific values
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
mkdir -p infrastructure/{dev,staging,prod}

# Copy all files to dev environment
cp -r *.tf modules infrastructure/dev/
cp environments/dev.tfvars infrastructure/dev/terraform.tfvars

# Copy all files to staging environment
cp -r *.tf modules infrastructure/staging/
cp environments/staging.tfvars infrastructure/staging/terraform.tfvars

# Copy all files to prod environment
cp -r *.tf modules infrastructure/prod/
cp terraform.tfvars infrastructure/prod/terraform.tfvars

# Initialize and apply in each directory independently
cd infrastructure/dev
terraform init
terraform plan
terraform apply

cd ../staging
terraform init
terraform plan
terraform apply

cd ../prod
terraform init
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
# Create and switch to development workspace
terraform workspace new dev
terraform workspace select dev
terraform apply -var-file="environments/dev.tfvars"

# Create and switch to staging workspace
terraform workspace new staging
terraform workspace select staging
terraform apply -var-file="environments/staging.tfvars"

# Create and switch to production workspace
terraform workspace new prod
terraform workspace select prod
terraform apply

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

### Option 3: Using Remote Backend with Workspaces

For team collaboration, use GCS backend with workspaces (see provider.tf for configuration).

## Key Differences Between Environments

### Development Environment
- **Cost Optimization**: Uses preemptible nodes, smaller instances, minimal resources
- **Accessibility**: Public IPs enabled for easier access
- **Protection**: Deletion protection disabled for easy cleanup
- **Scaling**: Can scale to zero nodes to save costs
- **Backups**: Disabled to reduce costs
- **High Availability**: Disabled (BASIC tier for Redis, ZONAL for CloudSQL)

### Staging Environment
- **Production-like**: Mimics production configuration but with moderate resources
- **Security**: Private IPs only, similar to production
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

## Environment Variables to Update

Before deploying, ensure you update these critical variables in each environment file:

1. **gcp_project**: Replace with your actual GCP project ID
2. **gcp_region**: Adjust if deploying to different regions
3. **Database credentials**: Use Secret Manager for production passwords
4. **CIDR ranges**: Adjust if you have network conflicts

## Best Practices

1. **State Management**: Always use separate state files for each environment (workspaces handle this automatically)
2. **Secret Management**: Never commit passwords to version control. Use GCP Secret Manager
3. **Testing**: Always test changes in dev, then staging, before applying to production
4. **Backup**: Take snapshots before major changes in production
5. **Monitoring**: Set up monitoring and alerting for each environment

## Customization

To create a custom environment configuration:

1. Copy an existing `.tfvars` file
2. Modify the values according to your requirements
3. Save with a descriptive name (e.g., `qa.tfvars`, `demo.tfvars`)
4. Use with `terraform apply -var-file="environments/your-env.tfvars"`

## 🔐 Remote State Management

For production use, configure remote state backend in `provider.tf`. The GCS backend configuration is included but commented out. Uncomment and configure it for your environment:

```hcl
terraform {
  backend "gcs" {
    bucket = "your-terraform-state-bucket"
    prefix = "terraform/state"
  }
}
```

When using workspaces with GCS backend, states are stored as:
- `terraform/state/default.tfstate` (default workspace)
- `terraform/state/dev.tfstate` (dev workspace)
- `terraform/state/staging.tfstate` (staging workspace)
- `terraform/state/prod.tfstate` (prod workspace)