# ============================================================================
# Development Environment Configuration
# ============================================================================
gcp_project = "your-dev-project-id" # Replace with actual dev project ID
gcp_region  = "us-central1"

# ============================================================================
# Environment and Naming Configuration
# ============================================================================
environment  = "dev"
project_name = "ruh-ai"

# ============================================================================
# VPC Network Configuration
# ============================================================================
# Subnet CIDR ranges (can use smaller ranges for dev)
public_subnet_1_cidr  = "10.0.1.0/24"
public_subnet_2_cidr  = "10.0.2.0/24"
private_subnet_1_cidr = "10.0.5.0/24"
private_subnet_2_cidr = "10.0.6.0/24"

# NAT Configuration
nat_ip_allocate_option             = "AUTO_ONLY" # Auto-allocate for dev
source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
nat_log_enable                     = false # Disable logging in dev to save costs
nat_log_filter                     = "ERRORS_ONLY"

# ============================================================================
# GKE Cluster Configuration - Cost Optimized for Development
# ============================================================================
# Cluster settings
cluster_kubernetes_version = "1.32.6-gke.1096000"
release_channel            = "REGULAR"
deletion_protection        = false # Allow deletion in dev
enable_workload_identity   = true

# Private cluster configuration
enable_private_endpoint = false
enable_private_nodes    = false # Public nodes for easier access in dev
master_ip_range         = "172.16.0.0/28"

# Secondary IP ranges for GKE
pods_ip_range                 = "10.48.0.0/14"
services_ip_range             = "10.52.0.0/20"
pod_secondary_range_name      = "gke-pods-range"
services_secondary_range_name = "gke-services-range"

# Node pool configuration - Minimal for dev
initial_node_count   = 1
min_node_count       = 0               # Scale to zero when not in use
max_node_count       = 2               # Lower max for dev
preemptible_nodes    = true            # Use preemptible nodes to save costs
machine_type         = "e2-small"      # Smaller instance type
livekit_machine_type = "e2-standard-2" # Smaller for dev
node_disk_size_gb    = 30              # Smaller disk
node_disk_type       = "pd-standard"   # Standard disk for cost savings

# Node management
node_auto_upgrade = true
node_auto_repair  = true
max_surge         = 1
max_unavailable   = 1 # Allow more unavailable in dev

# ============================================================================
# CloudSQL Configuration - Minimal for Development
# ============================================================================
# Network configuration
cidr_block_psql               = "10.150.0.0"
private_ip_prefix_length_psql = 24
enable_public_ip              = true # Public IP for easier access

# Database configuration
database_version        = "POSTGRES_16" # Can use older version in dev
sql_tier                = "db-f1-micro" # Smallest instance
sql_edition             = "ENTERPRISE"
availability_type       = "ZONAL" # No HA in dev
sql_deletion_protection = false   # Allow deletion in dev

# Disk configuration
disk_size             = 10       # Minimal disk size
disk_type             = "PD_HDD" # Cheaper disk type
disk_autoresize       = true
disk_autoresize_limit = 50 # Limit growth in dev

# Backup configuration - Minimal
backup_enabled                 = false # No backups in dev
backup_start_time              = "03:00"
backup_location                = "us"
point_in_time_recovery_enabled = false
transaction_log_retention_days = 1
retained_backups               = 1

# Database credentials
db_name = "devdb"
db_user = "devuser"

# ============================================================================
# Redis Configuration - Basic for Development
# ============================================================================
# Network configuration
cidr_block_redis               = "10.150.2.0"
private_ip_prefix_length_redis = 24

# Redis instance configuration - Minimal
redis_version        = "REDIS_7_2"
redis_memory_size_gb = 1       # Minimum memory
redis_tier           = "BASIC" # No HA in dev
redis_replica_count  = 0       # No replicas

# Location configuration
redis_location_id             = "us-central1-a"
redis_alternative_location_id = "" # Not needed for BASIC tier

# Network and security
redis_connect_mode            = "PRIVATE_SERVICE_ACCESS"
redis_auth_enabled            = false # Simplified auth in dev
redis_transit_encryption_mode = "DISABLED"

# Persistence configuration
redis_persistence_mode   = "DISABLED"
redis_read_replicas_mode = "READ_REPLICAS_DISABLED"

# Maintenance window
maintenance_window_day  = "SUNDAY"
maintenance_window_hour = 3 # 3 AM UTC