variable "gcp_project" {
  description = "GCP Project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP Region"
  type        = string
}

variable "name" {
  description = "Name prefix for resources"
  type        = string
}

variable "vpc_network_id" {
  description = "VPC network ID for private IP configuration"
  type        = string
}

variable "private_vpc_connection" {
  description = "The shared private VPC connection from VPC module"
  type        = string
}

# Database Configuration
variable "database_version" {
  description = "Database version (e.g., POSTGRES_16, POSTGRES_17, MYSQL_8_0)"
  type        = string
  default     = "POSTGRES_16"
}

variable "sql_tier" {
  description = "Machine tier for the database instance"
  type        = string
  default     = "db-custom-1-3840"
}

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

# Disk Configuration
variable "disk_size" {
  description = "Initial disk size in GB"
  type        = number
  default     = 20
}

variable "disk_type" {
  description = "Type of disk (PD_SSD or PD_HDD)"
  type        = string
  default     = "PD_SSD"
}

variable "disk_autoresize" {
  description = "Enable disk autoresize"
  type        = bool
  default     = true
}

variable "disk_autoresize_limit" {
  description = "Maximum disk size for autoresize (0 = unlimited)"
  type        = number
  default     = 0
}

# Backup Configuration
variable "backup_enabled" {
  description = "Enable automated backups"
  type        = bool
  default     = true
}

variable "backup_start_time" {
  description = "Start time for backups in HH:MM format"
  type        = string
  default     = "12:00"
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

# Network Configuration
variable "ipv4_enabled" {
  description = "Enable public IPv4 address"
  type        = bool
  default     = true
}

variable "authorized_networks" {
  description = "List of authorized networks for public IP access"
  type = list(object({
    name  = string
    value = string
  }))
  default = []
}

variable "ssl_mode" {
  description = "SSL mode for connections"
  type        = string
  default     = "ALLOW_UNENCRYPTED_AND_ENCRYPTED"
}

# Query Insights Configuration
variable "query_insights_enabled" {
  description = "Enable Query Insights"
  type        = bool
  default     = false
}

variable "query_plans_per_minute" {
  description = "Number of query plans per minute to collect"
  type        = number
  default     = 0
}

variable "query_string_length" {
  description = "Maximum query string length to log"
  type        = number
  default     = 1024
}

# Maintenance Configuration
variable "maintenance_window_day" {
  description = "Day of week for maintenance window (1-7, 1=Monday)"
  type        = number
  default     = 7
}

variable "maintenance_window_hour" {
  description = "Hour of day for maintenance window (0-23)"
  type        = number
  default     = 0
}

variable "maintenance_update_track" {
  description = "Update track for maintenance"
  type        = string
  default     = "canary"
}

# Location Configuration
variable "preferred_zone" {
  description = "Preferred zone for the database instance"
  type        = string
  default     = ""
}

# Data Cache Configuration
variable "data_cache_enabled" {
  description = "Enable data cache"
  type        = bool
  default     = false
}

# Protection and Labels
variable "sql_deletion_protection" {
  description = "Enable deletion protection for the database instance"
  type        = bool
  default     = true
}

variable "sql_labels" {
  description = "Labels to apply to the database instance"
  type        = map(string)
  default     = {}
}

# Database and User Configuration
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

# variable "additional_databases" {
#   description = "List of additional database names to create"
#   type        = list(string)
#   default     = []
# }

# variable "additional_users" {
#   description = "Map of additional users to create (username = password)"
#   type        = map(string)
#   default     = {}
#   sensitive   = true
# }

# Service Networking
variable "private_ip_prefix_length_psql" {
  description = "Prefix length for the private IP address range"
  type        = number
  default     = 24
}
variable "cidr_block_psql" {
  description = "CIDR block for the private IP address range"
  type        = string
  default     = ""
}