# # ============================================================================
# # GCP Core Configuration
# # ============================================================================
# gcp_project = "ruh-ai-qa" # TODO: Replace with actual GCP project ID
# gcp_region  = "us-central1"

# # ============================================================================
# # Environment and Naming Configuration
# # ============================================================================
# environment  = "qa"   # Options: dev, staging, prod
# project_name = "ruh-ai" # Base name for all resources

# # ============================================================================
# # VPC Network Configuration
# # ============================================================================
# # Subnet CIDR ranges
# public_subnet_1_cidr  = "10.0.1.0/24"
# public_subnet_2_cidr  = "10.0.2.0/24"
# private_subnet_1_cidr = "10.0.5.0/24"
# private_subnet_2_cidr = "10.0.6.0/24" # GKE subnet

# # NAT Configuration
# nat_ip_allocate_option             = "MANUAL_ONLY"
# source_subnetwork_ip_ranges_to_nat = "LIST_OF_SUBNETWORKS"
# nat_log_enable                     = true
# nat_log_filter                     = "ERRORS_ONLY"

# # ============================================================================
# # GKE Cluster Configuration
# # ============================================================================
# # Cluster settings
# # cluster_kubernetes_version = "1.32.6-gke.1096000"
# release_channel          = "REGULAR"
# deletion_protection      = true # Set to false for dev/test environments
# enable_workload_identity = true

# # Private cluster configuration
# # For private nodes with public master access, keep private endpoint false
# # But we need to ensure proper configuration
# enable_private_endpoint = false # Master API remains publicly accessible
# enable_private_nodes    = true  # Nodes use private IPs only
# master_ip_range         = "172.16.0.0/28"

# # Secondary IP ranges for GKE
# pods_ip_range                 = "10.48.0.0/14"
# services_ip_range             = "10.52.0.0/20"
# pod_secondary_range_name      = "gke-pods-range"
# services_secondary_range_name = "gke-services-range"

# # ============================================================================
# # General Node Pool Configuration
# # ============================================================================
# initial_node_count = 1
# min_node_count     = 1
# max_node_count     = 5
# preemptible_nodes  = false
# machine_type       = "e2-standard-4"
# node_disk_size_gb  = 50
# node_disk_type     = "pd-balanced"
# node_labels        = {}
# node_resource_label_type = "general"  # Resource label type for node pool
# node_tags          = []
# node_auto_upgrade  = true
# node_auto_repair   = true
# max_surge          = 1
# max_unavailable    = 0

# # ============================================================================
# # Livekit Node Pool Configuration
# # ============================================================================
# livekit_initial_node_count = 1
# livekit_min_node_count     = 1
# livekit_max_node_count     = 2
# livekit_preemptible_nodes  = false
# livekit_machine_type       = "n2-custom-12-10240"
# livekit_node_disk_size_gb  = 50
# livekit_node_disk_type     = "pd-balanced"
# livekit_node_labels        = { dedicated = "livekit" }
# livekit_resource_label_type = "livekit"  # Resource label type for livekit node pool
# livekit_node_tags          = []
# livekit_node_auto_upgrade  = true
# livekit_node_auto_repair   = true
# livekit_max_surge          = 1
# livekit_max_unavailable    = 0
# # ============================================================================
# # embedding Node Pool Configuration
# # ============================================================================
# embedding_initial_node_count = 1
# embedding_min_node_count     = 1
# embedding_max_node_count     = 2
# embedding_preemptible_nodes  = false
# embedding_machine_type       = "n2-standard-4"
# embedding_node_disk_size_gb  = 100
# embedding_node_disk_type     = "pd-standard"
# embedding_node_labels        = { dedicated = "embedding" }
# embedding_resource_label_type = "embedding"  # Resource label type for embedding node pool
# embedding_node_tags          = []
# embedding_node_auto_upgrade  = true
# embedding_node_auto_repair   = true
# embedding_max_surge          = 1
# embedding_max_unavailable    = 0

# # ============================================================================
# # Service Networking Configuration (Shared by CloudSQL, Redis, etc.)
# # ============================================================================
# # Unified IP range for all Google-managed services
# # Using /16 provides 65,536 IPs for all services combined
# private_services_ip_range         = "10.150.0.0"
# private_services_ip_prefix_length = 16 # /16 = 10.150.0.0 - 10.150.255.255

# # ============================================================================
# # CloudSQL Configuration
# # ============================================================================
# # Network configuration
# enable_public_ip = true # Set to false for production security

# # Database configuration
# database_version        = "POSTGRES_17"
# sql_tier                = "db-custom-2-3840"
# sql_edition             = "ENTERPRISE"
# availability_type       = "REGIONAL" # Use REGIONAL for production HA
# sql_deletion_protection = false

# # Disk configuration
# disk_size             = 20
# disk_type             = "PD_SSD"
# disk_autoresize       = true
# disk_autoresize_limit = 0 # 0 = unlimited

# # Backup configuration
# backup_enabled                 = true
# backup_start_time              = "16:00" # 4:00 PM UTC (10:00 AM CST / 11:00 AM CDT)
# backup_location                = "us"
# point_in_time_recovery_enabled = true
# transaction_log_retention_days = 7
# retained_backups               = 7

# # Database credentials
# # db_name = "main" # Changed from "postgres" - PostgreSQL auto-creates "postgres" database
# # db_user = "postgres"
# # db_password = "dummy-password-please-change" # Store in Secret Manager

# # ============================================================================
# # Redis Configuration
# # ============================================================================
# # Redis instance configuration
# redis_version        = "REDIS_7_2"
# redis_memory_size_gb = 2
# redis_tier           = "STANDARD_HA"
# redis_replica_count  = 1

# # Location configuration
# redis_location_id             = "us-central1-a"
# redis_alternative_location_id = "us-central1-c"

# # Network and security
# redis_connect_mode            = "PRIVATE_SERVICE_ACCESS"
# redis_auth_enabled            = true
# redis_transit_encryption_mode = "DISABLED" # Enable for production

# # Persistence configuration
# redis_persistence_mode   = "DISABLED" # Consider RDB for production
# redis_read_replicas_mode = "READ_REPLICAS_DISABLED"

# # Maintenance window
# # This configures when Redis maintenance operations can occur
# maintenance_window_day  = "SUNDAY" # Day of the week for maintenance
# maintenance_window_hour = 1        # Hour in 24-hour format (UTC timezone)
# # Current setting: Sunday at 1:00 AM UTC
# # For US Central: Sunday at 7:00 PM CST (UTC-6) or 8:00 PM CDT (UTC-5)

# # ============================================================================
# # GCS Configuration
# # ============================================================================
# # GCS Module Configuration
# bucket_name   = "example-bucket-name"
# location      = "us"
# storage_class = "STANDARD"
# retention_period     = 604800 # 7 days
# cors_origin          = ["https://*.ruh.ai", "http://*.ruh.ai"]
# cors_method          = ["GET", "HEAD", "PUT", "OPTIONS"]
# cors_response_header = ["Content-Type", "Access-Control-Allow-Origin", "x-goog-meta-*"]
# cors_max_age_seconds = 3600

# # ============================================================================
# # Environment-Specific Overrides
# # ============================================================================
# # For development environment, you might want to override:
# # - deletion_protection = false
# # - sql_deletion_protection = false
# # - availability_type = "ZONAL"
# # - preemptible_nodes = true (to save costs)
# # - min_node_count = 0 (to scale down to zero)
# # - redis_tier = "BASIC" (for non-HA in dev)
# # - enable_public_ip = true (for easier access in dev)

# # ============================================================================
# # OIDC Configuration for GitHub Actions
# # ============================================================================
# # REQUIRED: This must be configured for OIDC to work
# github_org = "your-github-org" # TODO: Replace with your GitHub organization

# # OPTIONAL: Only override these if you need different values than the defaults
# # The module provides sensible defaults for all of these

# # Custom pool and provider IDs (defaults: "github-pool" and "github-provider")
# # oidc_pool_id     = "custom-pool-id"
# # oidc_provider_id = "custom-provider-id"

# # Custom service account ID (default: "github-actions-sa")
# # oidc_service_account_id = "custom-sa-id"

# # Override default IAM roles (default includes: container.developer, artifactregistry.writer,
# # iam.workloadIdentityUser, run.admin, secretmanager.secretAccessor)
# # oidc_service_account_roles = [
# #   "roles/container.developer",
# #   "roles/artifactregistry.writer",
# #   "roles/iam.workloadIdentityUser",
# #   "roles/run.admin",
# #   "roles/secretmanager.secretAccessor",
# #   "roles/cloudsql.client",  # Add if needed
# #   "roles/redis.editor",     # Add if needed
# # ]

# # Environment-specific service accounts (optional - for advanced setups)
# # oidc_environment_service_accounts = {
# #   "prod" = {
# #     account_id       = "github-actions-prod"
# #     display_name     = "GitHub Actions Prod"
# #     description      = "Service account for production deployments"
# #     roles            = ["roles/container.admin", "roles/storage.admin"]
# #     allowed_branches = ["main", "master"]
# #   }
# # }

# # ============================================================================
# # Artifact Registry Configuration
# # ============================================================================
# # List of Docker repositories to create
# # artifact_registry_repositories = [
# #   "developer-ruh-ai",
# #   "mcp-server",
# #   "mcp-server-deployment",
# #   "ruh-ai",
# #   "ruh-catalyst",
# #   "ruh-cms",
# #   "ruh-common",
# #   "ruh-helm",
# #   "ruh-sdr",
# #   "ruh-servers",
# #   "voice-ruh-ai"
# # ]

# # Repository format (DOCKER, MAVEN, NPM, etc.)
# # artifact_registry_format = "DOCKER"

# # Whether tags are immutable within the repositories
# # artifact_registry_immutable_tags = false

# # Cleanup policies configuration
# # artifact_registry_enable_cleanup = false  # Enable for automatic cleanup
# # artifact_registry_cleanup_tag_state = "ANY"  # TAGGED, UNTAGGED, or ANY
# # artifact_registry_cleanup_older_than = "30d"  # Delete artifacts older than 30 days
# # artifact_registry_cleanup_tag_prefixes = []  # Tag prefixes to match for cleanup