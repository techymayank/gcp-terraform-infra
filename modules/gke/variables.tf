variable "gcp_project" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP Region"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}
variable "name" {
  description = "Name prefix for resources"
  type        = string
}

# Network Configuration
variable "vpc_network_name" {
  description = "Name of the VPC network"
  type        = string
}

variable "gke_subnet_name" {
  description = "Name of the subnet for GKE cluster"
  type        = string
}

# variable "private_subnet_name" {
#   description = "DEPRECATED: Use gke_subnet_name instead"
#   type        = string
#   default     = ""
# }

# Cluster Configuration
# variable "cluster_kubernetes_version" {
#   description = "Kubernetes version for the GKE cluster"
#   type        = string
#   default     = "1.32.4-gke.1415000"
# }

# variable "node_kubernetes_version" {
#   description = "Kubernetes version for the node pool"
#   type        = string
#   default     = "1.32.4-gke.1415000"
# }

variable "deletion_protection" {
  description = "Whether or not to allow Terraform to destroy the cluster"
  type        = bool
  default     = false
}

variable "release_channel" {
  description = "The release channel of this cluster"
  type        = string
  default     = "REGULAR"
}

# Private Cluster Configuration
variable "enable_private_endpoint" {
  description = "Whether the master's internal IP address is used as the cluster endpoint"
  type        = bool
  default     = false
}

variable "enable_private_nodes" {
  description = "Whether nodes have internal IP addresses only"
  type        = bool
  default     = true
}

variable "master_ip_range" {
  description = "The IP range in CIDR notation to use for the hosted master network"
  type        = string
  default     = "172.16.0.0/28"
}

# Secondary IP Ranges
variable "pod_secondary_range_name" {
  description = "Name of the secondary range for pods"
  type        = string
  default     = "gke-pods-range"
}

variable "services_secondary_range_name" {
  description = "Name of the secondary range for services"
  type        = string
  default     = "gke-services-range"
}

# Workload Identity
variable "enable_workload_identity" {
  description = "Enable Workload Identity for the cluster"
  type        = bool
  default     = true
}

# Node Pool Configuration
variable "initial_node_count" {
  description = "Initial number of nodes in the node pool"
  type        = number
  default     = 1
}

variable "min_node_count" {
  description = "Minimum number of nodes in the node pool"
  type        = number
  default     = 1
}

variable "max_node_count" {
  description = "Maximum number of nodes in the node pool"
  type        = number
  default     = 3
}

variable "preemptible_nodes" {
  description = "Whether to use preemptible nodes"
  type        = bool
  default     = false
}

variable "machine_type" {
  description = "Machine type for the nodes"
  type        = string
  default     = "e2-medium"
}

variable "node_disk_size_gb" {
  description = "Size of the disk attached to each node, in GB"
  type        = number
  default     = 50
}

variable "node_disk_type" {
  description = "Type of the disk attached to each node"
  type        = string
  default     = "pd-standard"
}

variable "node_labels" {
  description = "Labels to apply to nodes"
  type        = map(string)
  default     = {}
}

variable "node_resource_label_type" {
  description = "Type label for the general node pool resource labels"
  type        = string
  default     = "general"
}

variable "node_tags" {
  description = "Network tags to apply to nodes"
  type        = list(string)
  default     = []
}

variable "node_auto_upgrade" {
  description = "Whether the nodes will be automatically upgraded"
  type        = bool
  default     = true
}

variable "node_auto_repair" {
  description = "Whether the nodes will be automatically repaired"
  type        = bool
  default     = true
}

variable "max_surge" {
  description = "Max number of node instances that can be created beyond the current size during upgrades"
  type        = number
  default     = 1
}

variable "max_unavailable" {
  description = "Max number of node instances that can be unavailable during upgrades"
  type        = number
  default     = 0
}

# Separate variables for linux_nodepool_2 (livekit)
variable "livekit_initial_node_count" {
  description = "Initial number of nodes in the livekit node pool"
  type        = number
  default     = 1
}

variable "livekit_min_node_count" {
  description = "Minimum number of nodes in the livekit node pool"
  type        = number
  default     = 1
}

variable "livekit_max_node_count" {
  description = "Maximum number of nodes in the livekit node pool"
  type        = number
  default     = 3
}

variable "livekit_preemptible_nodes" {
  description = "Whether to use preemptible nodes in the livekit node pool"
  type        = bool
  default     = false
}

variable "livekit_machine_type" {
  description = "Machine type for the livekit node pool"
  type        = string
  default     = "e2-medium"
}

variable "livekit_node_disk_size_gb" {
  description = "Size of the disk attached to each livekit node, in GB"
  type        = number
  default     = 50
}

variable "livekit_node_disk_type" {
  description = "Type of the disk attached to each livekit node"
  type        = string
  default     = "pd-standard"
}

variable "livekit_node_labels" {
  description = "Labels to apply to livekit nodes"
  type        = map(string)
  default     = {}
}

variable "livekit_resource_label_type" {
  description = "Type label for the livekit node pool resource labels"
  type        = string
  default     = "livekit"
}

variable "livekit_node_tags" {
  description = "Network tags to apply to livekit nodes"
  type        = list(string)
  default     = []
}

variable "livekit_node_auto_upgrade" {
  description = "Whether the livekit nodes will be automatically upgraded"
  type        = bool
  default     = true
}

variable "livekit_node_auto_repair" {
  description = "Whether the livekit nodes will be automatically repaired"
  type        = bool
  default     = true
}

variable "livekit_max_surge" {
  description = "Max number of livekit node instances that can be created beyond the current size during upgrades"
  type        = number
  default     = 1
}

variable "livekit_max_unavailable" {
  description = "Max number of livekit node instances that can be unavailable during upgrades"
  type        = number
  default     = 0
}

# Legacy variables for backward compatibility
# variable "http_lb_disabled" {
#   description = "DEPRECATED: HTTP Load Balancing is always enabled"
#   type        = bool
#   default     = false
# }

# variable "hpa_enabled" {
#   description = "DEPRECATED: HPA is always enabled"
#   type        = bool
#   default     = true
# }

# variable "datapath_provider" {
#   description = "The desired datapath provider for the cluster"
#   type        = string
#   default     = "ADVANCED_DATAPATH"
# }

# variable "gke_node_zones" {
#   description = "DEPRECATED: Zones are automatically selected"
#   type        = list(string)
#   default     = []
# }
# Variables for embedding node pool
variable "embedding_initial_node_count" {
  description = "Initial number of nodes for the embedding node pool"
  type        = number
  default     = 1
}

variable "embedding_min_node_count" {
  description = "Minimum number of nodes for the embedding node pool"
  type        = number
  default     = 1
}

variable "embedding_max_node_count" {
  description = "Maximum number of nodes for the embedding node pool"
  type        = number
  default     = 3
}

variable "embedding_preemptible_nodes" {
  description = "Whether the embedding node pool uses preemptible nodes"
  type        = bool
  default     = false
}

variable "embedding_machine_type" {
  description = "Machine type for the embedding node pool"
  type        = string
  default     = "e2-medium"
}

variable "embedding_node_disk_size_gb" {
  description = "Disk size in GB for the embedding node pool"
  type        = number
  default     = 100
}

variable "embedding_node_disk_type" {
  description = "Disk type for the embedding node pool"
  type        = string
  default     = "pd-standard"
}

variable "embedding_node_labels" {
  description = "Labels for the embedding node pool"
  type        = map(string)
  default     = {}
}

variable "embedding_resource_label_type" {
  description = "Type label for the embedding node pool resource labels"
  type        = string
  default     = "embedding"
}

variable "embedding_node_tags" {
  description = "Tags for the embedding node pool"
  type        = list(string)
  default     = []
}

variable "embedding_node_auto_upgrade" {
  description = "Whether to enable auto-upgrade for the embedding node pool"
  type        = bool
  default     = true
}

variable "embedding_node_auto_repair" {
  description = "Whether to enable auto-repair for the embedding node pool"
  type        = bool
  default     = true
}

variable "embedding_max_surge" {
  description = "Maximum surge for the embedding node pool upgrades"
  type        = number
  default     = 1
}

variable "embedding_max_unavailable" {
  description = "Maximum unavailable nodes during the embedding node pool upgrades"
  type        = number
  default     = 0
}
variable "common_tags" {
  description = "Common tags to be applied to the GKE cluster"
  type        = map(string)
  default     = {}
}