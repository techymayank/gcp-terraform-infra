
# GKE Outputs
output "gke_cluster_name" {
  description = "GKE cluster name"
  value       = module.gke.gke_cluster_name
}

output "gke_cluster_endpoint" {
  description = "GKE Cluster Endpoint"
  value       = module.gke.gke_cluster_endpoint
}

# CloudSQL Outputs
output "sql_instance_public_ip" {
  description = "The public IP address of the Cloud SQL instance"
  value       = module.cloudsql.sql_instance_public_ip
}

output "sql_instance_private_ip" {
  description = "The private IP address of the Cloud SQL instance"
  value       = module.cloudsql.sql_instance_private_ip
}

output "sql_instance_connection_name" {
  description = "The connection name of the Cloud SQL instance for Cloud SQL Proxy"
  value       = module.cloudsql.sql_instance_connection_name
}

# Redis Outputs
output "redis_instance_ip" {
  description = "The private IP address of the Redis instance"
  value       = module.redis.redis_host
}

output "redis_instance_port" {
  description = "The port of the Redis instance"
  value       = module.redis.redis_port
}

# Pub/Sub Outputs
output "pubsub_topic_names" {
  description = "Names of the Pub/Sub topics"
  value       = module.pubsub.pubsub_summary.topics
}

# Global outputs
output "region" {
  description = "The region of the cluster"
  value       = var.gcp_region
}

output "project_id" {
  description = "The project ID of the cluster"
  value       = var.gcp_project
}

output "environment" {
  description = "The environment of the cluster"
  value       = var.environment
}

output "project_name" {
  description = "The project name of the cluster"
  value       = var.project_name
}
# output "cloudsql_private_ip" {
#   description = "The private IP address of the Cloud SQL instance"
#   value       = module.cloudsql.sql_instance_private_ip
# }

# output "redis_private_ip" {
#   description = "The private IP address of the Redis instance"
#   value       = module.redis.redis_instance_private_ip
# }

# OIDC Outputs for GitHub Actions
output "workload_identity_provider" {
  description = "The full workload identity provider resource name for GitHub Actions"
  value       = module.oidc.workload_identity_provider
}

output "github_actions_service_account" {
  description = "The email of the GitHub Actions service account"
  value       = module.oidc.service_account_email
}

output "github_actions_configuration" {
  description = "Configuration values for GitHub Actions workflows"
  value       = module.oidc.github_actions_configuration
}

output "oidc_setup_instructions" {
  description = "Instructions for setting up GitHub Actions with OIDC"
  value       = module.oidc.setup_instructions
}

# Artifact Registry Outputs
output "artifact_registry_repository_ids" {
  description = "Map of Artifact Registry repository names to their IDs"
  value       = module.artifact_registry.repository_ids
}

output "artifact_registry_repository_urls" {
  description = "Map of Artifact Registry repository names to their URLs"
  value       = module.artifact_registry.repository_urls
}

output "artifact_registry_region" {
  description = "The region where Artifact Registry repositories are created"
  value       = module.artifact_registry.region
}