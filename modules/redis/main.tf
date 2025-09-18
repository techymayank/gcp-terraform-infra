# Redis Instance - Production configuration matching existing infrastructure
resource "google_redis_instance" "redis_instance" {
  name                    = "${var.name}-redis"
  project                 = var.gcp_project
  region                  = var.gcp_region
  location_id             = var.location_id
  alternative_location_id = var.alternative_location_id
  
  # Memory and tier configuration
  memory_size_gb = var.redis_memory_size_gb
  tier           = var.redis_tier
  replica_count  = var.replica_count
  
  # Redis version
  redis_version = var.redis_version
  
  # Network configuration
  authorized_network = var.vpc_network_id
  connect_mode       = var.redis_connect_mode
  
  # Security configuration
  auth_enabled            = var.auth_enabled
  transit_encryption_mode = var.transit_encryption_mode
  
  # Persistence configuration
  persistence_config {
    persistence_mode = var.persistence_mode
  }
  
  # Read replicas configuration
  read_replicas_mode = var.read_replicas_mode
  
  # Maintenance policy
  dynamic "maintenance_policy" {
    for_each = var.maintenance_window_day != null ? [1] : []
    content {
      weekly_maintenance_window {
        day = var.maintenance_window_day
        start_time {
          hours   = var.maintenance_window_hour
          minutes = 0
          seconds = 0
          nanos   = 0
        }
      }
    }
  }
  
  # Labels
  labels = var.redis_labels
  
  # Prevent accidental deletion
  lifecycle {
    prevent_destroy = false  # Set to true in production
  }
}