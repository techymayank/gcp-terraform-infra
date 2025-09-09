variable "gcp_project" {
  description = "Project in which GCP Resources to be created"
  type        = string
}

variable "gcp_region" {
  description = "Region in which GCP Resources to be created"
  type        = string
}

variable "vpc_network_id" {
  description = "The ID of the VPC network"
  type        = string
}

variable "name" {
  description = "Name of the resources"
  type        = string
}

# Redis configuration
variable "redis_version" {
  description = "The version of Redis to use"
  type        = string
  default     = "REDIS_7_2"
}

variable "redis_memory_size_gb" {
  description = "Redis memory size in GB"
  type        = number
  default     = 2
}

variable "redis_tier" {
  description = "Redis tier (BASIC or STANDARD_HA)"
  type        = string
  default     = "STANDARD_HA"
}

variable "replica_count" {
  description = "Number of replicas"
  type        = number
  default     = 1
}

# Location configuration
variable "location_id" {
  description = "The zone where the instance will be provisioned"
  type        = string
  default     = "us-central1-a"
}

variable "alternative_location_id" {
  description = "The alternative zone for HA instances"
  type        = string
  default     = "us-central1-c"
}

# Network configuration
variable "cidr_block_redis" {
  description = "CIDR block for the private IP address range"
  type        = string
  default     = ""
}

variable "private_ip_prefix_length_redis" {
  description = "Prefix length for the private IP address range"
  type        = number
  default     = 24
}

variable "redis_connect_mode" {
  description = "Redis connect mode (DIRECT_PEERING or PRIVATE_SERVICE_ACCESS)"
  type        = string
  default     = "PRIVATE_SERVICE_ACCESS"
}

# Security configuration
variable "auth_enabled" {
  description = "Enable authentication for Redis"
  type        = bool
  default     = true
}

variable "transit_encryption_mode" {
  description = "Transit encryption mode (DISABLED or SERVER_AUTHENTICATION)"
  type        = string
  default     = "DISABLED"
}

# Persistence configuration
variable "persistence_mode" {
  description = "Persistence mode (DISABLED or RDB)"
  type        = string
  default     = "DISABLED"
}

# Read replicas configuration
variable "read_replicas_mode" {
  description = "Read replicas mode"
  type        = string
  default     = "READ_REPLICAS_DISABLED"
}

# Maintenance window
variable "maintenance_window_day" {
  description = "The day of the week for maintenance (MONDAY, TUESDAY, etc.)"
  type        = string
  default     = null
}

variable "maintenance_window_hour" {
  description = "The hour of the day for maintenance (0-23)"
  type        = number
  default     = 0
}

# Labels
variable "redis_labels" {
  description = "Labels to apply to the Redis instance"
  type        = map(string)
  default     = {}
}

# Legacy variable for backward compatibility
# variable "prevent_destroy" {
#   description = "Prevent destroy for Redis instance"
#   type        = bool
#   default     = false
# }
