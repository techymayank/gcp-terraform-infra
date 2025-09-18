# ============================================================================
# Staging Environment Configuration
# ============================================================================
gcp_project = "your-staging-project-id"  # Replace with actual staging project ID
gcp_region  = "us-central1"

# ============================================================================
# Environment and Naming Configuration
# ============================================================================
environment  = "staging"
project_name = "ruh-ai"

# ============================================================================
# VPC Network Configuration
# ============================================================================
# Subnet CIDR ranges
public_subnet_1_cidr  = "10.0.1.0/24"
public_subnet_2_cidr  = "10.0.2.0/24"
private_subnet_1_cidr = "10.0.5.0/24"
private_subnet_2_cidr = "10.0.6.0/24"

# NAT Configuration
nat_ip_allocate_option             = "MANUAL_ONLY"
source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"
nat_log_enable                     = true
nat_log_filter                     = "ERRORS_ONLY"

# ============================================================================
# GKE Cluster Configuration - Balanced for Staging
# ============================================================================
# Cluster settings
cluster_kubernetes_version = "1.32.6-gke.1096000"
release_channel           = "REGULAR"
deletion_protection       = true  # Protect staging cluster
enable_workload_identity  = true

# Private cluster configuration
enable_private_endpoint = false
enable_private_nodes    = true  # Private nodes for security
master_ip_range        = "172.16.0.0/28"

# Secondary IP ranges for GKE
pods_ip_range                 = "10.48.0.0/14"
services_ip_range             = "10.52.0.0/20"
pod_secondary_range_name      = "gke-pods-range"
services_secondary_range_name = "gke-services-range"

# Node pool configuration - Moderate for staging
initial_node_count   = 1
min_node_count       = 1  # Keep at least one node running
max_node_count       = 3  # Allow scaling for load testing
preemptible_nodes    = false  # Use regular nodes for stability
machine_type         = "e2-standard-2"  # Moderate instance type
livekit_machine_type = "n2-custom-8-8192"  # Moderate for staging
node_disk_size_gb    = 40
node_disk_type       = "pd-balanced"  # Balanced performance

# Node management
node_auto_upgrade = true
node_auto_repair  = true
max_surge         = 1
max_unavailable   = 0  # Don't allow unavailable nodes

# ============================================================================
# CloudSQL Configuration - Production-like for Staging
# ============================================================================
# Network configuration
cidr_block_psql               = "10.150.0.0"
private_ip_prefix_length_psql = 24
enable_public_ip              = false  # Private only for security

# Database configuration
database_version        = "POSTGRES_17"  # Match production version
sql_tier               = "db-custom-2-8192"  # Moderate instance
sql_edition            = "ENTERPRISE"
availability_type      = "ZONAL"  # Single zone for staging
sql_deletion_protection = true  # Protect staging data

# Disk configuration
disk_size             = 20
disk_type             = "PD_SSD"  # SSD for performance
disk_autoresize       = true
disk_autoresize_limit = 100  # Limit growth

# Backup configuration
backup_enabled                 = true
backup_start_time              = "04:00"  # Different time from prod
backup_location                = "us"
point_in_time_recovery_enabled = true
transaction_log_retention_days = 3  # Shorter retention
retained_backups               = 3

# Database credentials
db_name = "stagingdb"
db_user = "staginguser"

# ============================================================================
# Redis Configuration - Production-like for Staging
# ============================================================================
# Network configuration
cidr_block_redis               = "10.150.2.0"
private_ip_prefix_length_redis = 24

# Redis instance configuration
redis_version        = "REDIS_7_2"
redis_memory_size_gb = 2
redis_tier           = "STANDARD_HA"  # HA for reliability testing
redis_replica_count  = 1

# Location configuration
redis_location_id             = "us-central1-a"
redis_alternative_location_id = "us-central1-c"

# Network and security
redis_connect_mode      = "PRIVATE_SERVICE_ACCESS"
redis_auth_enabled      = true
redis_transit_encryption_mode = "DISABLED"  # Can enable for security testing

# Persistence configuration
redis_persistence_mode   = "RDB"  # Enable persistence for testing
redis_read_replicas_mode = "READ_REPLICAS_DISABLED"

# Maintenance window
maintenance_window_day  = "SATURDAY"
maintenance_window_hour = 2  # 2 AM UTC