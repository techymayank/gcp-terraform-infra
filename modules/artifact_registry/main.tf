# modules/artifact_registry/main.tf
# Artifact Registry module for managing Docker repositories

# Create Artifact Registry repositories
resource "google_artifact_registry_repository" "repositories" {
  for_each = toset(var.repositories)

  project       = var.project_id
  location      = var.region
  repository_id = each.value
  description   = "Docker repository for ${each.value}"
  format        = var.format

  # Docker-specific configuration
  docker_config {
    immutable_tags = var.immutable_tags
  }

  # Cleanup policies (optional)
  dynamic "cleanup_policies" {
    for_each = var.enable_cleanup_policies ? [1] : []
    content {
      id     = "${each.value}-cleanup-policy"
      action = "DELETE"
      
      condition {
        tag_state    = var.cleanup_tag_state
        older_than   = var.cleanup_older_than
        tag_prefixes = var.cleanup_tag_prefixes
      }
    }
  }

  # Labels
  labels = var.common_labels
}