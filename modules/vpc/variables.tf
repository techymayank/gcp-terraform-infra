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

# Network configuration
# variable "routing_mode" {
#   description = "The network routing mode"
#   type        = string
#   default     = "REGIONAL"
# }

# variable "mtu" {
#   description = "Maximum Transmission Unit in bytes"
#   type        = number
#   default     = 0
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

# variable "pod_secondary_range_name" {
#   description = "Name of the secondary range for pods"
#   type        = string
#   default     = "gke-pods-range"
# }

# variable "services_secondary_range_name" {
#   description = "Name of the secondary range for services"
#   type        = string
#   default     = "gke-services-range"
# }

# Private Google Access
variable "private_ip_google_access" {
  description = "Whether to enable Private Google Access for subnets"
  type        = bool
  default     = true
}

# NAT Configuration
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

# Legacy variables for backward compatibility (deprecated)
# variable "public_subnet_cidrs" {
#   description = "DEPRECATED: Use public_subnet_1_cidr and public_subnet_2_cidr instead"
#   type        = list(string)
#   default     = []
# }

# variable "private_subnet_cidrs" {
#   description = "DEPRECATED: Use private_subnet_1_cidr and private_subnet_2_cidr instead"
#   type        = list(string)
#   default     = []
# }

# Service Networking for Private Service Connection
# Unified IP range for all Google-managed services
variable "private_services_ip_range" {
  description = "Unified IP range for all Google-managed services (CloudSQL, Redis, etc.)"
  type        = string
  default     = "10.150.0.0"
}

variable "private_services_ip_prefix_length" {
  description = "Prefix length for private services IP range (/16 recommended for production)"
  type        = number
  default     = 16  # Provides 10.150.0.0 - 10.150.255.255 (65,536 IPs)
}