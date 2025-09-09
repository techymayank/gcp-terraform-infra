# Shared Service Networking Connection for Private Services
# This creates a single peering connection with a unified IP range for all Google-managed services

# Single unified IP range for all Google-managed services (CloudSQL, Redis, Filestore, etc.)
# Using a /16 provides 65,536 IPs for all services
resource "google_compute_global_address" "private_services_ip" {
  name          = "${var.name}-private-services-ip"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  address       = var.private_services_ip_range
  prefix_length = var.private_services_ip_prefix_length
  network       = google_compute_network.vpc_network.id
  project       = var.gcp_project
  description   = "Unified private IP range for all Google-managed services"
}

# Single Service Networking Connection
resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.vpc_network.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_services_ip.name]
  
  deletion_policy = "ABANDON"  # Prevents accidental deletion of the peering
}

# Note: Google Cloud will automatically allocate IPs from this range to services
# in the order they are created. Services cannot choose specific IPs within the range.
#
# IP Allocation Strategy:
# - 10.150.0.0/16 provides IPs from 10.150.0.1 to 10.150.255.254
# - CloudSQL instances will get IPs allocated first (if created first)
# - Redis instances will get subsequent IPs
# - This provides ~65,000 IPs for all Google-managed services