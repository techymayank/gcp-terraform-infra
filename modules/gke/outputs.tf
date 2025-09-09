
# Terraform Outputs
output "gke_cluster_name" {
  description = "GKE cluster name"
  value       = google_container_cluster.gke_cluster.name
}

output "gke_cluster_location" {
  description = "GKE Cluster location"
  value       = google_container_cluster.gke_cluster.location
}

output "gke_cluster_endpoint" {
  description = "GKE Cluster Endpoint"
  value       = google_container_cluster.gke_cluster.endpoint
}

output "gke_cluster_master_version" {
  description = "GKE Cluster master version"
  value       = google_container_cluster.gke_cluster.master_version
}

output "gke_cluster_ca_certificate" {
  description = "GKE Cluster CA certificate"
  value       = google_container_cluster.gke_cluster.master_auth.0.cluster_ca_certificate
  sensitive   = true
}

# Terraform Outputs: Linux NodePool
output "gke_linux_nodepool_1_id" {
  description = "GKE Linux Node Pool 1 ID"
  value       = google_container_node_pool.linux_nodepool_1.id
}
output "gke_linux_nodepool_1_version" {
  description = "GKE Linux Node Pool 1 version"
  value       = google_container_node_pool.linux_nodepool_1.version
}


# Diagnostic output to validate GKE configuration
output "debug_gke_info" {
  description = "Debug information for GKE cluster configuration validation"
  value = {
    cluster_name    = google_container_cluster.gke_cluster.name
    expected_name   = "${var.name}-cluster"
    actual_subnet   = google_container_cluster.gke_cluster.subnetwork
    network         = google_container_cluster.gke_cluster.network
    pod_range       = google_container_cluster.gke_cluster.ip_allocation_policy[0].cluster_secondary_range_name
    services_range  = google_container_cluster.gke_cluster.ip_allocation_policy[0].services_secondary_range_name
    node_locations  = google_container_cluster.gke_cluster.node_locations
    cluster_version = google_container_cluster.gke_cluster.master_version
    expected_vs_terraformer = {
      expected_cluster    = "${var.name}-cluster"
      terraformer_cluster = "ruh-ai-dev-cluster"
      matches             = "${var.name}-cluster" == "ruh-ai-dev-cluster"
    }
    node_pool_info = {
      name         = google_container_node_pool.linux_nodepool_1.name
      machine_type = google_container_node_pool.linux_nodepool_1.node_config[0].machine_type
      disk_size    = google_container_node_pool.linux_nodepool_1.node_config[0].disk_size_gb
      disk_type    = google_container_node_pool.linux_nodepool_1.node_config[0].disk_type
    }
  }
}
