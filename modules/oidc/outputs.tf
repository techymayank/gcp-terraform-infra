# modules/oidc/outputs.tf
# Outputs for OIDC module

output "workload_identity_pool_id" {
  description = "The ID of the Workload Identity Pool"
  value       = google_iam_workload_identity_pool.github_pool.workload_identity_pool_id
}

output "workload_identity_pool_name" {
  description = "The full resource name of the Workload Identity Pool"
  value       = google_iam_workload_identity_pool.github_pool.name
}

output "provider_id" {
  description = "The ID of the OIDC provider"
  value       = google_iam_workload_identity_pool_provider.github_provider.workload_identity_pool_provider_id
}

output "provider_name" {
  description = "The full resource name of the OIDC provider"
  value       = google_iam_workload_identity_pool_provider.github_provider.name
}

output "workload_identity_provider" {
  description = "The full workload identity provider resource name for GitHub Actions"
  value       = "projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${var.pool_id}/providers/${var.provider_id}"
}

output "service_account_email" {
  description = "The email of the GitHub Actions service account"
  value       = google_service_account.github_actions.email
}

output "service_account_id" {
  description = "The ID of the GitHub Actions service account"
  value       = google_service_account.github_actions.id
}

output "service_account_name" {
  description = "The fully qualified name of the GitHub Actions service account"
  value       = google_service_account.github_actions.name
}

output "project_number" {
  description = "The GCP project number"
  value       = data.google_project.project.number
}

output "environment_service_accounts" {
  description = "Map of environment-specific service account emails"
  value = {
    for env_name, account in google_service_account.environment_accounts :
    env_name => {
      email = account.email
      id    = account.id
      name  = account.name
    }
  }
}

output "github_actions_configuration" {
  description = "Configuration values for GitHub Actions workflows"
  value = {
    workload_identity_provider = "projects/${data.google_project.project.number}/locations/global/workloadIdentityPools/${var.pool_id}/providers/${var.provider_id}"
    service_account            = google_service_account.github_actions.email
    project_id                 = var.project_id
    project_number             = data.google_project.project.number
  }
}

output "setup_instructions" {
  description = "Instructions for setting up GitHub Actions workflow"
  value = <<-EOT
    GitHub Actions OIDC Setup Instructions:
    ========================================
    
    1. Add the following permissions to your GitHub Actions job:
       permissions:
         contents: read
         id-token: write
    
    2. Use the following authentication step in your workflow:
       - name: Authenticate to Google Cloud
         uses: google-github-actions/auth@v2
         with:
           workload_identity_provider: '${google_iam_workload_identity_pool_provider.github_provider.name}'
           service_account: '${google_service_account.github_actions.email}'
    
    3. Workload Identity Provider: 
       ${google_iam_workload_identity_pool_provider.github_provider.name}
    
    4. Service Account Email: 
       ${google_service_account.github_actions.email}
    
    5. Project ID: ${var.project_id}
    6. Project Number: ${data.google_project.project.number}
  EOT
}