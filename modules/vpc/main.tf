# --------------------------------------
# VPC Network
# --------------------------------------
resource "google_compute_network" "vpc_network" {
  name                                      = "${var.name}-vpc"
  auto_create_subnetworks                   = false
  project                                   = var.gcp_project
  # routing_mode                              = "REGIONAL"
  # mtu                                       = 0
  # enable_ula_internal_ipv6                  = false
  # delete_default_routes_on_create           = false
  # network_firewall_policy_enforcement_order = "AFTER_CLASSIC_FIREWALL"
}

# --------------------------------------
# Public Subnets
# --------------------------------------
resource "google_compute_subnetwork" "public_subnet_1" {
  name                       = "${var.name}-public-subnet-1"
  ip_cidr_range              = var.public_subnet_1_cidr
  region                     = var.gcp_region
  network                    = google_compute_network.vpc_network.id
  project                    = var.gcp_project
  # private_ip_google_access   = false
  # private_ipv6_google_access = "DISABLE_GOOGLE_ACCESS"
  # purpose                    = "PRIVATE"
  # stack_type                 = "IPV4_ONLY"
  # enable_flow_logs           = false
}

resource "google_compute_subnetwork" "public_subnet_2" {
  name                       = "${var.name}-public-subnet-2"
  ip_cidr_range              = var.public_subnet_2_cidr
  region                     = var.gcp_region
  network                    = google_compute_network.vpc_network.id
  project                    = var.gcp_project
  # private_ip_google_access   = false
  # private_ipv6_google_access = "DISABLE_GOOGLE_ACCESS"
  # purpose                    = "PRIVATE"
  # stack_type                 = "IPV4_ONLY"
  # enable_flow_logs           = false
}

# --------------------------------------
# Private Subnets
# --------------------------------------
resource "google_compute_subnetwork" "private_subnet_1" {
  name                       = "${var.name}-private-subnet-1"
  ip_cidr_range              = var.private_subnet_1_cidr
  region                     = var.gcp_region
  network                    = google_compute_network.vpc_network.id
  project                    = var.gcp_project
  private_ip_google_access   = true
  # private_ipv6_google_access = "DISABLE_GOOGLE_ACCESS"
  # purpose                    = "PRIVATE"
  # stack_type                 = "IPV4_ONLY"
  # enable_flow_logs           = false
}

# Private subnet with GKE secondary ranges
resource "google_compute_subnetwork" "private_subnet_2" {
  name                       = "${var.name}-private-subnet-2"
  ip_cidr_range              = var.private_subnet_2_cidr
  region                     = var.gcp_region
  network                    = google_compute_network.vpc_network.id
  project                    = var.gcp_project
  private_ip_google_access   = true
  # private_ipv6_google_access = "DISABLE_GOOGLE_ACCESS"
  # purpose                    = "PRIVATE"
  # stack_type                 = "IPV4_ONLY"
  # enable_flow_logs           = false

  secondary_ip_range {
    range_name    = "gke-pods-range"
    ip_cidr_range = var.pods_ip_range
  }

  secondary_ip_range {
    range_name    = "gke-services-range"
    ip_cidr_range = var.services_ip_range
  }
}

# --------------------------------------
# Cloud NAT Setup
# --------------------------------------

# Reserve external IP for NAT Gateway
resource "google_compute_address" "nat_ip" {
  name    = "${var.name}-nat-ip"
  region  = var.gcp_region
  project = var.gcp_project
}

# Cloud Router
resource "google_compute_router" "nat_router" {
  name    = "${var.name}-router"
  network = google_compute_network.vpc_network.id
  region  = var.gcp_region
  project = var.gcp_project
}

# NAT Gateway
resource "google_compute_router_nat" "nat_gateway" {
  name                               = "${var.name}-nat-gateway"
  router                             = google_compute_router.nat_router.name
  region                             = var.gcp_region
  nat_ip_allocate_option             = var.nat_ip_allocate_option
  nat_ips                            = [google_compute_address.nat_ip.self_link]
  source_subnetwork_ip_ranges_to_nat = var.source_subnetwork_ip_ranges_to_nat
  project                            = var.gcp_project

  subnetwork {
    name                    = google_compute_subnetwork.private_subnet_2.self_link
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }

  subnetwork {
    name                    = google_compute_subnetwork.private_subnet_1.self_link
    source_ip_ranges_to_nat = ["ALL_IP_RANGES"]
  }
  
  log_config {
    enable = var.nat_log_enable
    filter = var.nat_log_filter
  }
}
