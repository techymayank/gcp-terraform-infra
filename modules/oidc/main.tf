# modules/oidc/main.tf
# OpenID Connect (OIDC) configuration for GitHub Actions authentication to GCP

# Get the project number from the project ID
data "google_project" "project" {
  project_id = var.project_id
}

# Create Workload Identity Pool
resource "google_iam_workload_identity_pool" "github_pool" {
  project                   = var.project_id
  workload_identity_pool_id = var.pool_id
  display_name              = "GitHub Actions Pool"
  description               = "Workload Identity Pool for GitHub Actions OIDC authentication"
  disabled                  = false
}

# Create OIDC Identity Provider
resource "google_iam_workload_identity_pool_provider" "github_provider" {
  project                            = var.project_id
  workload_identity_pool_id          = google_iam_workload_identity_pool.github_pool.workload_identity_pool_id
  workload_identity_pool_provider_id = var.provider_id
  display_name                        = "GitHub Provider"
  description                         = "OIDC provider for GitHub Actions"
  disabled                            = false

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
    # allowed_audiences is optional and can be left empty for default
  }

  # Attribute mapping - essential mapping for GitHub Actions
  attribute_mapping = {
    "google.subject"             = "assertion.sub"
    "attribute.actor"            = "assertion.actor"
    "attribute.repository"       = "assertion.repository"
    "attribute.repository_owner" = "assertion.repository_owner"
  }

  # Attribute condition - restrict access to the specified GitHub organization
  attribute_condition = "assertion.repository_owner == '${var.github_org}'"
}

# Create Service Account for GitHub Actions
resource "google_service_account" "github_actions" {
  project      = var.project_id
  account_id   = var.service_account_id
  display_name = "GitHub Actions Service Account"
  description  = "Service account for GitHub Actions workflows using OIDC authentication"
}

# Grant required roles to the service account
resource "google_project_iam_member" "github_actions_roles" {
  for_each = toset(var.service_account_roles)
  
  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.github_actions.email}"
}

# Get the default Compute Engine service account
data "google_compute_default_service_account" "default" {
  project = var.project_id
}

# Grant Service Account User role on the default Compute Engine service account
# This allows the GitHub Actions service account to impersonate the Compute Engine default service account
resource "google_service_account_iam_member" "github_actions_compute_user" {
  service_account_id = "projects/${var.project_id}/serviceAccounts/${data.google_compute_default_service_account.default.email}"
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.github_actions.email}"
}

# Allow Workload Identity Pool to impersonate Service Account
# This binding allows all repositories in the GitHub organization to use the service account
resource "google_service_account_iam_binding" "workload_identity_user" {
  service_account_id = google_service_account.github_actions.name
  role               = "roles/iam.workloadIdentityUser"

  members = [
    # Grant access to all repositories in the organization
    "principalSet://iam.googleapis.com/projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${var.pool_id}/attribute.repository_owner/${var.github_org}"
  ]
}

# Optional: Create additional service accounts for different environments
resource "google_service_account" "environment_accounts" {
  for_each = var.environment_service_accounts

  project      = var.project_id
  account_id   = each.value.account_id
  display_name = each.value.display_name
  description  = each.value.description
}

# Grant roles to environment-specific service accounts
resource "google_project_iam_member" "environment_roles" {
  for_each = {
    for item in flatten([
      for env_name, env_config in var.environment_service_accounts : [
        for role in env_config.roles : {
          key  = "${env_name}-${role}"
          env  = env_name
          role = role
        }
      ]
    ]) : item.key => item
  }

  project = var.project_id
  role    = each.value.role
  member  = "serviceAccount:${google_service_account.environment_accounts[each.value.env].email}"
}

# Allow environment-specific service accounts to be impersonated
resource "google_service_account_iam_binding" "environment_workload_identity" {
  for_each = var.environment_service_accounts

  service_account_id = google_service_account.environment_accounts[each.key].name
  role               = "roles/iam.workloadIdentityUser"

  members = each.value.allowed_branches != null ? [
    # Restrict to specific branches
    for branch in each.value.allowed_branches :
    "principalSet://iam.googleapis.com/projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${var.pool_id}/attribute.ref/refs/heads/${branch}"
  ] : [
    # Allow all repositories in the org
    "principalSet://iam.googleapis.com/projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${var.pool_id}/attribute.repository_owner/${var.github_org}"
  ]
}