# GCP Configuration
variable "gcp_project" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

# Naming Configuration
variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name prefix"
  type        = string
  default     = "ruh-ai"
}

# GKE Configuration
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
  description = "Enable deletion protection for GKE cluster"
  type        = bool
  default     = false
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

variable "machine_type" {
  description = "Machine type for GKE nodes"
  type        = string
  default     = "e2-medium"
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

# livekit nodepool variables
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
  default     = { dedicated = "livekit" }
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
# variable "livekit_machine_type" {
#   description = "Machine type for the nodes"
#   type        = string
#   default     = "e2-medium"
# }

# Service Networking Configuration (for CloudSQL, Redis, and other Google-managed services)
variable "private_services_ip_range" {
  description = "Unified IP range for all Google-managed services (CloudSQL, Redis, etc.)"
  type        = string
  default     = "10.150.0.0"
}

variable "private_services_ip_prefix_length" {
  description = "Prefix length for private services IP range (/16 recommended for production)"
  type        = number
  default     = 16 # Provides 10.150.0.0 - 10.150.255.255 (65,536 IPs)
}

# CloudSQL Configuration
variable "database_version" {
  description = "Database version for CloudSQL"
  type        = string
  default     = "POSTGRES_16"
}

variable "sql_tier" {
  description = "Machine tier for CloudSQL instance"
  type        = string
  default     = "db-custom-1-3840"
}

variable "enable_public_ip" {
  description = "Enable public IP for CloudSQL"
  type        = bool
  default     = false
}

variable "sql_deletion_protection" {
  description = "Enable deletion protection for CloudSQL"
  type        = bool
  default     = true
}

# variable "db_name" {
#   description = "Name of the default database"
#   type        = string
#   default     = "main"
# }

# variable "db_user" {
#   description = "Name of the default database user"
#   type        = string
#   default     = "admin"
# }

# variable "db_password" {
#   description = "Password for the default database user"
#   type        = string
#   sensitive   = true
# }

# Redis Configuration
variable "redis_version" {
  description = "Redis version"
  type        = string
  default     = "REDIS_7_2"
}

variable "redis_memory_size_gb" {
  description = "Memory size for Redis instance in GB"
  type        = number
  default     = 1
}

variable "redis_tier" {
  description = "Service tier for Redis"
  type        = string
  default     = "BASIC"
}

# variable "redis_configs" {
#   description = "Redis configuration parameters"
#   type        = map(string)
#   default     = {}
# }

variable "redis_auth_enabled" {
  description = "Enable authentication for Redis"
  type        = bool
  default     = true
}

variable "redis_transit_encryption_mode" {
  description = "Transit encryption mode for Redis"
  type        = string
  default     = "DISABLED"
}

variable "maintenance_window_day" {
  description = "Day of week for maintenance window (MONDAY, TUESDAY, etc.)"
  type        = string
  default     = "SUNDAY"
}

variable "maintenance_window_hour" {
  description = "Hour of day for maintenance window"
  type        = number
  default     = 1
}

# # Legacy Pub/Sub variable for backward compatibility
# variable "topic_name" {
#   description = "DEPRECATED: Pub/Sub topics are now hardcoded in the module to match existing infrastructure"
#   type        = string
#   default     = ""
# }

# variable "public_subnet_cidrs" {
#   description = "DEPRECATED: Subnet CIDRs are now hardcoded in main.tf"
#   type        = list(string)
#   default     = []
# }

# variable "private_subnet_cidrs" {
#   description = "DEPRECATED: Subnet CIDRs are now hardcoded in main.tf"
#   type        = list(string)
#   default     = []
# }

# Public subnet configurations
variable "public_subnet_1_cidr" {
  description = "CIDR range for public subnet 1"
  type        = string
  default     = "10.0.1.0/24"
}

variable "public_subnet_2_cidr" {
  description = "CIDR range for public subnet 2"
  type        = string
  default     = "10.0.2.0/24"
}

# Private subnet configurations
variable "private_subnet_1_cidr" {
  description = "CIDR range for private subnet 1"
  type        = string
  default     = "10.0.5.0/24"
}

variable "private_subnet_2_cidr" {
  description = "CIDR range for private subnet 2 (GKE subnet)"
  type        = string
  default     = "10.0.6.0/24"
}

# GKE secondary ranges
variable "pods_ip_range" {
  description = "Secondary IP range for GKE pods"
  type        = string
  default     = "10.48.0.0/14"
}

variable "services_ip_range" {
  description = "Secondary IP range for GKE services"
  type        = string
  default     = "10.52.0.0/20"
}

variable "master_ip_range" {
  description = "The IP range in CIDR notation to use for the hosted master network"
  type        = string
  default     = "172.16.0.0/28"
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

# VPC NAT Configuration
variable "nat_ip_allocate_option" {
  description = "How external IPs should be allocated for NAT"
  type        = string
  default     = "MANUAL_ONLY"
}

variable "source_subnetwork_ip_ranges_to_nat" {
  description = "How NAT should be configured per subnetwork"
  type        = string
  default     = "LIST_OF_SUBNETWORKS"
}

variable "nat_log_enable" {
  description = "Whether to enable logging for NAT"
  type        = bool
  default     = true
}

variable "nat_log_filter" {
  description = "Specifies the desired filtering of logs on NAT"
  type        = string
  default     = "ERRORS_ONLY"
}

# GKE Cluster Configuration
variable "release_channel" {
  description = "The release channel of this cluster"
  type        = string
  default     = "REGULAR"
}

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

variable "enable_workload_identity" {
  description = "Enable Workload Identity for the cluster"
  type        = bool
  default     = true
}

variable "initial_node_count" {
  description = "Initial number of nodes in the node pool"
  type        = number
  default     = 1
}

variable "preemptible_nodes" {
  description = "Whether to use preemptible nodes"
  type        = bool
  default     = false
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

# CloudSQL Configuration
variable "sql_edition" {
  description = "Edition of the database instance"
  type        = string
  default     = "ENTERPRISE"
}

variable "availability_type" {
  description = "Availability type for the database"
  type        = string
  default     = "ZONAL"
}

variable "disk_size" {
  description = "Initial disk size in GB for CloudSQL"
  type        = number
  default     = 20
}

variable "disk_type" {
  description = "Type of disk for CloudSQL (PD_SSD or PD_HDD)"
  type        = string
  default     = "PD_SSD"
}

variable "disk_autoresize" {
  description = "Enable disk autoresize for CloudSQL"
  type        = bool
  default     = true
}

variable "disk_autoresize_limit" {
  description = "Maximum disk size for autoresize (0 = unlimited)"
  type        = number
  default     = 0
}

variable "backup_enabled" {
  description = "Enable automated backups for CloudSQL"
  type        = bool
  default     = true
}

variable "backup_start_time" {
  description = "Start time for backups in HH:MM format"
  type        = string
  default     = "16:00"
}

variable "backup_location" {
  description = "Location for backups"
  type        = string
  default     = "us"
}

variable "point_in_time_recovery_enabled" {
  description = "Enable point-in-time recovery"
  type        = bool
  default     = true
}

variable "transaction_log_retention_days" {
  description = "Number of days to retain transaction logs"
  type        = number
  default     = 7
}

variable "retained_backups" {
  description = "Number of backups to retain"
  type        = number
  default     = 7
}

# Redis Additional Configuration
variable "redis_replica_count" {
  description = "Number of Redis replicas"
  type        = number
  default     = 1
}

variable "redis_location_id" {
  description = "The zone where the Redis instance will be provisioned"
  type        = string
  default     = "us-central1-a"
}

variable "redis_alternative_location_id" {
  description = "The alternative zone for HA Redis instances"
  type        = string
  default     = "us-central1-c"
}

variable "redis_connect_mode" {
  description = "Redis connect mode (DIRECT_PEERING or PRIVATE_SERVICE_ACCESS)"
  type        = string
  default     = "PRIVATE_SERVICE_ACCESS"
}

variable "redis_persistence_mode" {
  description = "Persistence mode (DISABLED or RDB)"
  type        = string
  default     = "DISABLED"
}

variable "redis_read_replicas_mode" {
  description = "Read replicas mode"
  type        = string
  default     = "READ_REPLICAS_DISABLED"
}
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
variable "bucket_name" {
  description = "The name of the GCS bucket"
  type        = string
}

variable "location" {
  description = "The location of the GCS bucket"
  type        = string
  default     = "us" # Multi-region in the United States
}

variable "storage_class" {
  description = "The storage class of the GCS bucket"
  type        = string
  default     = "STANDARD"
}
variable "retention_period" {
  description = "The retention period for objects in the GCS bucket, in seconds"
  type        = number
  default     = 604800 # 7 days
}

variable "cors_origin" {
  description = "The allowed origins for CORS"
  type        = list(string)
  default     = ["https://*.ruh.ai", "http://*.ruh.ai"]
}

variable "cors_method" {
  description = "The allowed methods for CORS"
  type        = list(string)
  default     = ["GET", "HEAD", "PUT", "OPTIONS"]
}

variable "cors_response_header" {
  description = "The allowed response headers for CORS"
  type        = list(string)
  default     = ["Content-Type", "Access-Control-Allow-Origin", "x-goog-meta-*"]
}

variable "cors_max_age_seconds" {
  description = "The maximum age for CORS preflight requests"
  type        = number
  default     = 3600
}

# OIDC Configuration for GitHub Actions
variable "github_org" {
  description = "GitHub organization name for OIDC authentication"
  type        = string
}

# Optional OIDC Configuration (most have sensible defaults in the module)
variable "oidc_pool_id" {
  description = "The ID for the Workload Identity Pool"
  type        = string
  default     = "github-pool"
}

variable "oidc_provider_id" {
  description = "The ID for the OIDC provider"
  type        = string
  default     = "github-provider"
}

variable "oidc_service_account_id" {
  description = "The ID for the GitHub Actions service account"
  type        = string
  default     = "github-actions-sa"
}

variable "oidc_service_account_roles" {
  description = "List of IAM roles to grant to the GitHub Actions service account"
  type        = list(string)
  default = [
    "roles/container.developer",
    "roles/artifactregistry.writer",
    "roles/iam.workloadIdentityUser",
    "roles/run.admin",
    "roles/secretmanager.secretAccessor"
  ]
}

# Advanced OIDC Configuration (optional)
variable "oidc_environment_service_accounts" {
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

# Artifact Registry Configuration
variable "artifact_registry_repositories" {
  description = "List of Artifact Registry repository names to create"
  type        = list(string)
  default = [
    "developer-ruh-ai",
    "mcp-server",
    "mcp-server-deployment",
    "ruh-ai",
    "ruh-catalyst",
    "ruh-cms",
    "ruh-common",
    "ruh-helm",
    "ruh-sdr",
    "ruh-servers",
    "voice-ruh-ai"
  ]
}

variable "artifact_registry_format" {
  description = "The format of the Artifact Registry repositories (DOCKER, MAVEN, NPM, etc.)"
  type        = string
  default     = "DOCKER"
}

variable "artifact_registry_immutable_tags" {
  description = "Whether tags are immutable within the repositories"
  type        = bool
  default     = false
}

variable "artifact_registry_enable_cleanup" {
  description = "Whether to enable cleanup policies for the repositories"
  type        = bool
  default     = false
}

variable "artifact_registry_cleanup_tag_state" {
  description = "The tag state for cleanup policy (TAGGED, UNTAGGED, ANY)"
  type        = string
  default     = "ANY"
}

variable "artifact_registry_cleanup_older_than" {
  description = "Delete artifacts older than this duration (e.g., '30d' for 30 days)"
  type        = string
  default     = "30d"
}

variable "artifact_registry_cleanup_tag_prefixes" {
  description = "Tag prefixes to match for cleanup policy"
  type        = list(string)
  default     = []
}