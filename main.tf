# VPC Module
module "vpc" {
  source = "./modules/vpc"

  gcp_project = var.gcp_project
  gcp_region  = var.gcp_region
  name        = local.name

  # Subnet configurations
  public_subnet_1_cidr  = var.public_subnet_1_cidr
  public_subnet_2_cidr  = var.public_subnet_2_cidr
  private_subnet_1_cidr = var.private_subnet_1_cidr
  private_subnet_2_cidr = var.private_subnet_2_cidr

  # GKE secondary ranges
  pods_ip_range     = var.pods_ip_range
  services_ip_range = var.services_ip_range

  # NAT configuration
  nat_ip_allocate_option             = var.nat_ip_allocate_option
  source_subnetwork_ip_ranges_to_nat = var.source_subnetwork_ip_ranges_to_nat
  nat_log_enable                     = var.nat_log_enable
  nat_log_filter                     = var.nat_log_filter

  # Service Networking - Single unified IP range for all Google-managed services
  private_services_ip_range         = var.private_services_ip_range
  private_services_ip_prefix_length = var.private_services_ip_prefix_length
}

# GKE Module
module "gke" {
  source = "./modules/gke"

  gcp_project      = var.gcp_project
  gcp_region       = var.gcp_region
  name             = local.name
  vpc_network_name = module.vpc.vpc_network_name
  gke_subnet_name  = module.vpc.gke_subnet_name
  common_tags      = local.common_tags
  environment      = var.environment
  # Cluster configuration
  # cluster_kubernetes_version = var.cluster_kubernetes_version
  # node_kubernetes_version    = var.node_kubernetes_version
  deletion_protection = var.deletion_protection
  release_channel     = var.release_channel

  # Private cluster configuration
  enable_private_endpoint = var.enable_private_endpoint
  enable_private_nodes    = var.enable_private_nodes
  master_ip_range         = var.master_ip_range

  # Secondary ranges
  pod_secondary_range_name      = var.pod_secondary_range_name
  services_secondary_range_name = var.services_secondary_range_name

  # Workload Identity
  enable_workload_identity = var.enable_workload_identity

  # Node pool configuration
  initial_node_count       = var.initial_node_count
  min_node_count           = var.min_node_count
  max_node_count           = var.max_node_count
  preemptible_nodes        = var.preemptible_nodes
  machine_type             = var.machine_type
  node_disk_size_gb        = var.node_disk_size_gb
  node_disk_type           = var.node_disk_type
  node_labels              = var.node_labels
  node_resource_label_type = var.node_resource_label_type
  node_tags                = var.node_tags

  # livekit nodepool configuration
  livekit_initial_node_count  = var.livekit_initial_node_count
  livekit_min_node_count      = var.livekit_min_node_count
  livekit_max_node_count      = var.livekit_max_node_count
  livekit_preemptible_nodes   = var.livekit_preemptible_nodes
  livekit_machine_type        = var.livekit_machine_type
  livekit_node_disk_size_gb   = var.livekit_node_disk_size_gb
  livekit_node_disk_type      = var.livekit_node_disk_type
  livekit_node_labels         = var.livekit_node_labels
  livekit_resource_label_type = var.livekit_resource_label_type
  livekit_node_tags           = var.livekit_node_tags

  # Node management
  node_auto_upgrade = var.node_auto_upgrade
  node_auto_repair  = var.node_auto_repair
  max_surge         = var.max_surge
  max_unavailable   = var.max_unavailable

  # livekit node management
  livekit_node_auto_upgrade = var.livekit_node_auto_upgrade
  livekit_node_auto_repair  = var.livekit_node_auto_repair
  livekit_max_surge         = var.livekit_max_surge
  livekit_max_unavailable   = var.livekit_max_unavailable

  depends_on = [module.vpc]
  # embedding nodepool configuration
  embedding_initial_node_count  = var.embedding_initial_node_count
  embedding_min_node_count      = var.embedding_min_node_count
  embedding_max_node_count      = var.embedding_max_node_count
  embedding_preemptible_nodes   = var.embedding_preemptible_nodes
  embedding_machine_type        = var.embedding_machine_type
  embedding_node_disk_size_gb   = var.embedding_node_disk_size_gb
  embedding_node_disk_type      = var.embedding_node_disk_type
  embedding_node_labels         = var.embedding_node_labels
  embedding_resource_label_type = var.embedding_resource_label_type
  embedding_node_tags           = var.embedding_node_tags

  # embedding node management
  embedding_node_auto_upgrade = var.embedding_node_auto_upgrade
  embedding_node_auto_repair  = var.embedding_node_auto_repair
  embedding_max_surge         = var.embedding_max_surge
  embedding_max_unavailable   = var.embedding_max_unavailable
}

# CloudSQL Module
module "cloudsql" {
  source = "./modules/cloudsql"

  gcp_project            = var.gcp_project
  gcp_region             = var.gcp_region
  name                   = local.name
  vpc_network_id         = module.vpc.vpc_network_id
  private_vpc_connection = module.vpc.private_vpc_connection
  # CloudSQL-specific variables still needed by the module
  cidr_block_psql               = var.private_services_ip_range # Using unified range
  private_ip_prefix_length_psql = var.private_services_ip_prefix_length
  # Database configuration
  database_version  = var.database_version
  sql_tier          = var.sql_tier
  sql_edition       = var.sql_edition
  availability_type = var.availability_type

  # Disk configuration
  disk_size             = var.disk_size
  disk_type             = var.disk_type
  disk_autoresize       = var.disk_autoresize
  disk_autoresize_limit = var.disk_autoresize_limit

  # Backup configuration
  backup_enabled                 = var.backup_enabled
  backup_start_time              = var.backup_start_time
  backup_location                = var.backup_location
  point_in_time_recovery_enabled = var.point_in_time_recovery_enabled
  transaction_log_retention_days = var.transaction_log_retention_days
  retained_backups               = var.retained_backups

  # Network configuration
  ipv4_enabled = var.enable_public_ip
  # authorized_networks = var.enable_public_ip ? [
  #   {
  #     name  = "allow-all"
  #     value = "0.0.0.0/0"
  #   }
  # ] : []

  # Database and user
  # db_name = var.db_name
  # db_user = var.db_user
  # db_password = var.db_password

  # Protection
  sql_deletion_protection = var.sql_deletion_protection

  # Labels
  sql_labels = merge(
    local.common_tags,
    {
      managed_by = "terraform"
    }
  )

  depends_on = [module.vpc]
}

# Redis Module - Production configuration matching existing infrastructure
module "redis" {
  source = "./modules/redis"

  gcp_project    = var.gcp_project
  gcp_region     = var.gcp_region
  name           = local.name # Will create ruh-ai-dev-prod-redis
  vpc_network_id = module.vpc.vpc_network_id

  # Network configuration for private IP
  cidr_block_redis               = var.private_services_ip_range # Using unified range
  private_ip_prefix_length_redis = var.private_services_ip_prefix_length

  # Configuration matching ruh-ai-prod-redis
  redis_version        = var.redis_version
  redis_memory_size_gb = var.redis_memory_size_gb
  redis_tier           = var.redis_tier
  replica_count        = var.redis_replica_count

  # Location configuration
  location_id             = var.redis_location_id
  alternative_location_id = var.redis_alternative_location_id

  # Network and security
  redis_connect_mode      = var.redis_connect_mode
  auth_enabled            = var.redis_auth_enabled
  transit_encryption_mode = var.redis_transit_encryption_mode

  # Persistence
  persistence_mode   = var.redis_persistence_mode
  read_replicas_mode = var.redis_read_replicas_mode

  # Maintenance window (optional)
  maintenance_window_day  = var.maintenance_window_day
  maintenance_window_hour = var.maintenance_window_hour

  # Labels
  redis_labels = local.common_tags

  depends_on = [module.vpc]
}

# GCS Module
module "gcs" {
  source = "./modules/gcs"

  bucket_name          = var.bucket_name
  common_tags          = local.common_tags
  location             = var.location
  storage_class        = var.storage_class
  retention_period     = var.retention_period
  cors_origin          = var.cors_origin
  cors_method          = var.cors_method
  cors_response_header = var.cors_response_header
  cors_max_age_seconds = var.cors_max_age_seconds
}
# Pub/Sub Module - Direct configuration matching existing infrastructure
module "pubsub" {
  source = "./modules/pubsub"

  gcp_project = var.gcp_project
  environment = var.environment
  # name        = local.name

  # The module now directly creates the 6 topics and 1 subscription
  # that exist in the actual infrastructure as discovered by Terraformer
}

# OIDC Module - GitHub Actions authentication via Workload Identity Federation
module "oidc" {
  source = "./modules/oidc"

  project_id = var.gcp_project
  github_org = var.github_org

  # Optional: Override default IDs if needed
  pool_id            = var.oidc_pool_id
  provider_id        = var.oidc_provider_id
  service_account_id = var.oidc_service_account_id

  # Optional: Override default roles if needed
  service_account_roles = var.oidc_service_account_roles

  # Advanced: Environment-specific service accounts
  environment_service_accounts = var.oidc_environment_service_accounts

  # Common tags
  common_tags = local.common_tags
}

# Artifact Registry Module
module "artifact_registry" {
  source = "./modules/artifact_registry"

  project_id = var.gcp_project
  region     = var.gcp_region
  
  # Repository list (can be overridden in tfvars)
  repositories = var.artifact_registry_repositories
  
  # Repository configuration
  format         = var.artifact_registry_format
  immutable_tags = var.artifact_registry_immutable_tags
  
  # Cleanup policies - commented out, defaults to false in module
  # enable_cleanup_policies  = var.artifact_registry_enable_cleanup
  # cleanup_tag_state       = var.artifact_registry_cleanup_tag_state
  # cleanup_older_than      = var.artifact_registry_cleanup_older_than
  # cleanup_tag_prefixes    = var.artifact_registry_cleanup_tag_prefixes
  
  # Labels
  common_labels = local.common_tags
}
