# Terraform Settings Block
terraform {
  required_version = ">= 1.8, < 2.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0" # locks to 7.x but allows patch updates
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7" # locks to 3.7.x
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
  }

  #
  # Remote State Backend - GCS
  #
  # GCS stores Terraform state, while Firestore in Native mode handles locking.
  # Locking prevents concurrent applies that might corrupt state.
  #
  # One-time setup per project (required for locking):
  #   gcloud services enable storage.googleapis.com firestore.googleapis.com
  #   gcloud storage buckets create terraform-state-bucket \
  #       --location=us-central1 --uniform-bucket-level-access
  #   gcloud storage buckets update terraform-state-bucket --versioning
  #   gcloud firestore databases create \
  #       --region=us-central1 \
  #       --type=firestore-native
  #
  # ----------------------------
  # Option A: General backend (separate buckets per environment)
  # ----------------------------
  backend "gcs" {
    bucket = "ruh-ai-terraform-backend" # bucket dedicated for dev
    prefix = "gke-vpc"
  }
  #
  # State file path:
  #   gs://terraform-state-dev/gke-vpc/default.tfstate
  #
  # For prod, use a different bucket:
  #   gs://terraform-state-prod/gke-vpc/default.tfstate
  #
  # ----------------------------
  # Option B: Workspace backend (shared bucket for all envs)
  # ----------------------------
  # backend "gcs" {
  #   bucket = "terraform-state-shared"
  #   prefix = "gke-vpc"
  # }
  #
  # State file paths (automatically derived from workspaces):
  #   default: gs://terraform-state-shared/gke-vpc/default.tfstate
  #   dev:     gs://terraform-state-shared/gke-vpc/dev.tfstate
  #   prod:    gs://terraform-state-shared/gke-vpc/prod.tfstate
  #
}

# Terraform Provider Block
provider "google" {
  project = var.gcp_project
  region  = var.gcp_region
}

# Random provider (no config needed)
provider "random" {}

# Data source for GKE authentication
data "google_client_config" "default" {}

# Helm provider (for GKE releases)
provider "helm" {
  kubernetes {
    host                   = module.gke.gke_cluster_endpoint
    cluster_ca_certificate = base64decode(module.gke.gke_cluster_ca_certificate)
    token                  = data.google_client_config.default.access_token
  }
}

# Kubernetes provider
provider "kubernetes" {
  host                   = module.gke.gke_cluster_endpoint
  cluster_ca_certificate = base64decode(module.gke.gke_cluster_ca_certificate)
  token                  = data.google_client_config.default.access_token
}
