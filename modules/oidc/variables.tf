# modules/oidc/variables.tf
# Variables for OIDC module configuration

variable "project_id" {
  description = "The GCP project ID"
  type        = string
}

variable "pool_id" {
  description = "The ID for the Workload Identity Pool"
  type        = string
  default     = "github-pool"
}

variable "provider_id" {
  description = "The ID for the OIDC provider"
  type        = string
  default     = "github-provider"
}

variable "github_org" {
  description = "GitHub organization name"
  type        = string
}

variable "service_account_id" {
  description = "The ID for the service account"
  type        = string
  default     = "github-actions-sa"
}

variable "service_account_roles" {
  description = "List of IAM roles to grant to the service account"
  type        = list(string)
  default = [
    "roles/container.developer",
    "roles/artifactregistry.writer",
    "roles/iam.workloadIdentityUser",
    "roles/run.admin",
    "roles/secretmanager.secretAccessor"
  ]
}

variable "environment_service_accounts" {
  description = "Map of environment-specific service accounts"
  type = map(object({
    account_id       = string
    display_name     = string
    description      = string
    roles            = list(string)
    allowed_branches = list(string)
  }))
  default = {}
}

variable "common_tags" {
  description = "Common tags to apply to resources"
  type        = map(string)
  default     = {}
}