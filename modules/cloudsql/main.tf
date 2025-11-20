# CloudSQL Instance
resource "google_sql_database_instance" "sql_instance" {
  name                = "${var.name}-psql"
  database_version    = var.database_version
  region              = var.gcp_region
  project             = var.gcp_project
  deletion_protection = var.sql_deletion_protection

  settings {
    tier                  = var.sql_tier
    edition               = var.sql_edition
    availability_type     = var.availability_type
    disk_size             = var.disk_size
    disk_type             = var.disk_type
    disk_autoresize       = var.disk_autoresize
    disk_autoresize_limit = var.disk_autoresize_limit

    activation_policy = "ALWAYS"
    pricing_plan      = "PER_USE"

    # Backup Configuration
    backup_configuration {
      enabled                        = var.backup_enabled
      start_time                     = var.backup_start_time
      location                       = var.backup_location
      point_in_time_recovery_enabled = var.point_in_time_recovery_enabled
      transaction_log_retention_days = var.transaction_log_retention_days

      backup_retention_settings {
        retained_backups = var.retained_backups
        retention_unit   = "COUNT"
      }
    }

    # IP Configuration
    ip_configuration {
      ipv4_enabled    = var.ipv4_enabled
      private_network = var.vpc_network_id

      dynamic "authorized_networks" {
        for_each = var.authorized_networks
        content {
          name  = authorized_networks.value.name
          value = authorized_networks.value.value
        }
      }

      enable_private_path_for_google_cloud_services = false
      server_ca_mode                                = "GOOGLE_MANAGED_INTERNAL_CA"
      ssl_mode                                      = var.ssl_mode
    }

    # Insights Configuration
    insights_config {
      query_insights_enabled  = var.query_insights_enabled
      query_plans_per_minute  = var.query_plans_per_minute
      query_string_length     = var.query_string_length
      record_application_tags = false
      record_client_address   = false
    }

    # Maintenance Window
    maintenance_window {
      day          = var.maintenance_window_day
      hour         = var.maintenance_window_hour
      update_track = var.maintenance_update_track
    }

    # Location Preference
    # location_preference {
    #   zone = var.preferred_zone
    # }

    # Data Cache Config
    data_cache_config {
      data_cache_enabled = var.data_cache_enabled
    }

    # Additional Settings
    connector_enforcement        = "NOT_REQUIRED"
    deletion_protection_enabled  = var.sql_deletion_protection
    enable_dataplex_integration  = false
    enable_google_ml_integration = false

    user_labels = var.sql_labels
  }

  # CloudSQL will automatically use the service networking connection
  # that's been established for the VPC network specified in private_network
  # The module-level dependency in main.tf ensures the VPC module (with service networking)
  # completes before this CloudSQL instance is created
}