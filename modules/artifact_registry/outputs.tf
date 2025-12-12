# modules/artifact_registry/outputs.tf
# Outputs for Artifact Registry module

output "repository_ids" {
  description = "Map of repository names to their IDs"
  value = {
    for k, v in google_artifact_registry_repository.repositories : k => v.id
  }
}

output "repository_names" {
  description = "Map of repository names to their full resource names"
  value = {
    for k, v in google_artifact_registry_repository.repositories : k => v.name
  }
}

output "repository_urls" {
  description = "Map of repository names to their URLs"
  value = {
    for k, v in google_artifact_registry_repository.repositories : k => "${var.region}-docker.pkg.dev/${var.project_id}/${v.repository_id}"
  }
}

output "region" {
  description = "The region where repositories are created"
  value       = var.region
}

output "project_id" {
  description = "The project ID where repositories are created"
  value       = var.project_id
}