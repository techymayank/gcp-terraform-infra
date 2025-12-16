# Terraform Datasources
# Datasource: Get a list of Google Compute zones that are UP in a region
data "google_compute_zones" "available" {
  status = "UP"
  region = var.gcp_region
}

# Resource: GKE Cluster
resource "google_container_cluster" "gke_cluster" {
  name            = "${var.name}-cluster"
  resource_labels = var.common_tags
  location        = var.gcp_region
  # Don't specify min_master_version when using release channels
  # min_master_version = var.cluster_kubernetes_version

  # Node Locations: Get from Datasource: google_compute_zones
  node_locations = data.google_compute_zones.available.names

  # Create the smallest possible default node pool and immediately delete it.
  remove_default_node_pool = true
  initial_node_count       = 1

  # Network
  network    = var.vpc_network_name
  subnetwork = var.gke_subnet_name

  # Cluster configuration matching existing infrastructure
  # datapath_provider         = "ADVANCED_DATAPATH"
  default_max_pods_per_node = 110
  networking_mode           = "VPC_NATIVE"
  enable_shielded_nodes     = true

  # In production, change it to true (Enable it to avoid accidental deletion)
  deletion_protection = var.deletion_protection

  addons_config {
    http_load_balancing {
      disabled = false
    }
    horizontal_pod_autoscaling {
      disabled = false
    }
    network_policy_config {
      disabled = true
    }
    gce_persistent_disk_csi_driver_config {
      enabled = true
    }
    dns_cache_config {
      enabled = false
    }
    gcs_fuse_csi_driver_config {
      enabled = false
    }
  }

  # Vertical Pod Autoscaling configuration
  vertical_pod_autoscaling {
    enabled = true
  }

  cluster_autoscaling {
    enabled = false # Disabled because we're managing node pools separately
  }

  # database_encryption {
  #   state = "DECRYPTED"
  # }

  default_snat_status {
    disabled = true
  }

  # Binary Authorization
  binary_authorization {
    # enabled         = false
    evaluation_mode = "DISABLED"
  }

  # Logging and Monitoring
  logging_config {
    enable_components = ["SYSTEM_COMPONENTS"]
  }

  # logging_service = "logging.googleapis.com/kubernetes"

  monitoring_config {
    enable_components = ["SYSTEM_COMPONENTS", "APISERVER", "CONTROLLER_MANAGER", "SCHEDULER"]

    # managed_prometheus {
    #   enabled = false
    # }
  }

  # monitoring_service = "monitoring.googleapis.com/kubernetes"

  # Maintenance Policy
  maintenance_policy {
    recurring_window {
      start_time = "2025-09-06T00:00:00Z"
      end_time   = "2025-09-06T08:00:00Z"
      recurrence = "FREQ=WEEKLY;BYDAY=SA,SU"
    }
  }

  # Master Auth
  master_auth {
    client_certificate_config {
      issue_client_certificate = false
    }
  }

  # # Network Policy
  # network_policy {
  #   enabled  = false
  #   provider = "PROVIDER_UNSPECIFIED"
  # }

  # Notification Config
  # notification_config {
  #   pubsub {
  #     enabled = false
  #   }
  # }

  # Private Cluster Configurations
  private_cluster_config {
    # When enable_private_endpoint is false, the master is publicly accessible
    # When enable_private_nodes is true, nodes get private IPs only
    enable_private_endpoint = var.enable_private_endpoint
    enable_private_nodes    = var.enable_private_nodes
    master_ipv4_cidr_block  = var.master_ip_range

    # Only include master_global_access_config when needed
    # dynamic "master_global_access_config" {
    #   for_each = var.enable_private_endpoint ? [1] : []
    #   content {
    #     enabled = false
    #   }
    # }
  }

  # IP Address Ranges
  ip_allocation_policy {
    cluster_secondary_range_name  = var.pod_secondary_range_name
    services_secondary_range_name = var.services_secondary_range_name
  }

  # Allow access to Kubernetes master API Endpoint
  # Only configure this when the master endpoint is public
  dynamic "master_authorized_networks_config" {
    for_each = var.enable_private_endpoint ? [] : [1]
    content {
      cidr_blocks {
        cidr_block   = "0.0.0.0/0"
        display_name = "Access from anywhere"
      }
    }
  }

  # Release Channel
  release_channel {
    channel = var.release_channel
  }

  # Security Posture
  # security_posture_config {
  #   mode               = "BASIC"
  #   vulnerability_mode = "VULNERABILITY_DISABLED"
  # }

  # Service External IPs
  service_external_ips_config {
    enabled = false
  }

  # Workload Identity
  dynamic "workload_identity_config" {
    for_each = var.enable_workload_identity ? [1] : []
    content {
      workload_pool = "${var.gcp_project}.svc.id.goog"
    }
  }
}