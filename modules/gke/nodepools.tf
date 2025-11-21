# Resource: GKE Linux Node Pool 
resource "google_container_node_pool" "linux_nodepool_1" {
  name     = "${var.name}-linux-nodepool"
  location = var.gcp_region
  cluster  = google_container_cluster.gke_cluster.name
  # version            = var.node_kubernetes_version
  initial_node_count = var.initial_node_count

  autoscaling {
    total_min_node_count  = var.min_node_count
    total_max_node_count  = var.max_node_count
    location_policy = "BALANCED"
  }

  node_config {
    preemptible  = var.preemptible_nodes
    machine_type = var.machine_type
    disk_size_gb = var.node_disk_size_gb
    disk_type    = var.node_disk_type

    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles.
    service_account = google_service_account.gke_sa.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    # Node configuration defaults
    logging_variant = "DEFAULT"

    metadata = {
      disable-legacy-endpoints = "true"
    }

    labels = var.node_labels
    tags   = var.node_tags
    # Node pool Resource labels
    resource_labels = {
      environment        = var.environment
      component  = "nodepool"
      workload       = var.node_resource_label_type
      managed_by = "terraform"
    }

  }

  management {
    auto_upgrade = var.node_auto_upgrade
    auto_repair  = var.node_auto_repair
  }

  upgrade_settings {
    max_surge       = var.max_surge
    max_unavailable = var.max_unavailable
  }
}

# livekit node group
resource "google_container_node_pool" "linux_nodepool_2" {
  name     = "${var.name}-livekit-ng"
  location = var.gcp_region
  cluster  = google_container_cluster.gke_cluster.name
  # version            = var.node_kubernetes_version
  initial_node_count = var.livekit_initial_node_count

  autoscaling {
    total_min_node_count  = var.livekit_min_node_count
    total_max_node_count  = var.livekit_max_node_count
    location_policy = "BALANCED"
  }

  node_config {
    preemptible  = var.livekit_preemptible_nodes
    machine_type = var.livekit_machine_type
    disk_size_gb = var.livekit_node_disk_size_gb
    disk_type    = var.livekit_node_disk_type

    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles.
    service_account = google_service_account.gke_sa.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    # Node configuration defaults
    logging_variant = "DEFAULT"

    metadata = {
      disable-legacy-endpoints = "true"
    }

    labels = var.livekit_node_labels
    # Node pool Resource labels
    resource_labels = {
      environment        = var.environment
      component  = "nodepool"
      workload       = var.livekit_resource_label_type
      managed_by = "terraform"
    }

    # Taint that requires pods to tolerate it
    taint {
      key    = "dedicated"
      value  = "livekit"
      effect = "NO_SCHEDULE"
    }
    tags = var.livekit_node_tags
  }

  management {
    auto_upgrade = var.livekit_node_auto_upgrade
    auto_repair  = var.livekit_node_auto_repair
  }

  upgrade_settings {
    max_surge       = var.livekit_max_surge
    max_unavailable = var.livekit_max_unavailable
  }
}
# embedding node group
resource "google_container_node_pool" "linux_nodepool_3" {
  name     = "${var.name}-embedding-ng"
  location = var.gcp_region
  cluster  = google_container_cluster.gke_cluster.name
  # version            = var.node_kubernetes_version
  initial_node_count = var.embedding_initial_node_count

  autoscaling {
    total_min_node_count  = var.embedding_min_node_count
    total_max_node_count  = var.embedding_max_node_count
    location_policy = "BALANCED"
  }

  node_config {
    preemptible  = var.embedding_preemptible_nodes
    machine_type = var.embedding_machine_type
    disk_size_gb = var.embedding_node_disk_size_gb
    disk_type    = var.embedding_node_disk_type

    # Google recommends custom service accounts that have cloud-platform scope and permissions granted via IAM Roles.
    service_account = google_service_account.gke_sa.email
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    # Node configuration defaults
    logging_variant = "DEFAULT"

    metadata = {
      disable-legacy-endpoints = "true"
    }

    labels = var.embedding_node_labels
    # Node pool Resource labels
    resource_labels = {
      environment        = var.environment
      component  = "nodepool"
      workload       = var.embedding_resource_label_type
      managed_by = "terraform"
    }

    # Taint that requires pods to tolerate it
    taint {
      key    = "dedicated"
      value  = "embedding"
      effect = "NO_SCHEDULE"
    }
    tags = var.embedding_node_tags
  }

  management {
    auto_upgrade = var.embedding_node_auto_upgrade
    auto_repair  = var.embedding_node_auto_repair
  }

  upgrade_settings {
    max_surge       = var.embedding_max_surge
    max_unavailable = var.embedding_max_unavailable
  }
}