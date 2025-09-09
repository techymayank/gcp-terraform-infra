output "vpc_network_name" {
  description = "The name of the VPC network"
  value       = google_compute_network.vpc_network.name
}

output "vpc_network_id" {
  description = "The ID of the VPC network"
  value       = google_compute_network.vpc_network.id
}

output "vpc_network_self_link" {
  description = "The self link of the VPC network"
  value       = google_compute_network.vpc_network.self_link
}

# Public Subnet Outputs
output "public_subnet_1_name" {
  description = "The name of public subnet 1"
  value       = google_compute_subnetwork.public_subnet_1.name
}

output "public_subnet_1_id" {
  description = "The ID of public subnet 1"
  value       = google_compute_subnetwork.public_subnet_1.id
}

output "public_subnet_2_name" {
  description = "The name of public subnet 2"
  value       = google_compute_subnetwork.public_subnet_2.name
}

output "public_subnet_2_id" {
  description = "The ID of public subnet 2"
  value       = google_compute_subnetwork.public_subnet_2.id
}

# Private Subnet Outputs
output "private_subnet_1_name" {
  description = "The name of private subnet 1"
  value       = google_compute_subnetwork.private_subnet_1.name
}

output "private_subnet_1_id" {
  description = "The ID of private subnet 1"
  value       = google_compute_subnetwork.private_subnet_1.id
}

output "private_subnet_2_name" {
  description = "The name of private subnet 2 (GKE subnet)"
  value       = google_compute_subnetwork.private_subnet_2.name
}

output "private_subnet_2_id" {
  description = "The ID of private subnet 2 (GKE subnet)"
  value       = google_compute_subnetwork.private_subnet_2.id
}

output "private_subnet_2_self_link" {
  description = "The self link of private subnet 2 (GKE subnet)"
  value       = google_compute_subnetwork.private_subnet_2.self_link
}

# GKE specific outputs
output "gke_subnet_name" {
  description = "The name of the GKE subnet"
  value       = google_compute_subnetwork.private_subnet_2.name
}

output "gke_subnet_secondary_ranges" {
  description = "Secondary IP ranges for GKE"
  value       = google_compute_subnetwork.private_subnet_2.secondary_ip_range
}

# NAT outputs
output "nat_ip" {
  description = "The external IP address for NAT"
  value       = google_compute_address.nat_ip.address
}

output "router_name" {
  description = "The name of the Cloud Router"
  value       = google_compute_router.nat_router.name
}

# Diagnostic output to validate VPC configuration
output "debug_vpc_info" {
  description = "Debug information for VPC configuration validation"
  value = {
    vpc_name      = google_compute_network.vpc_network.name
    vpc_id        = google_compute_network.vpc_network.id
    vpc_self_link = google_compute_network.vpc_network.self_link
    expected_name = "${var.name}-vpc"
    public_subnets = {
      subnet_1 = {
        name   = google_compute_subnetwork.public_subnet_1.name
        cidr   = google_compute_subnetwork.public_subnet_1.ip_cidr_range
        region = google_compute_subnetwork.public_subnet_1.region
      }
      subnet_2 = {
        name   = google_compute_subnetwork.public_subnet_2.name
        cidr   = google_compute_subnetwork.public_subnet_2.ip_cidr_range
        region = google_compute_subnetwork.public_subnet_2.region
      }
    }
    private_subnets = {
      subnet_1 = {
        name   = google_compute_subnetwork.private_subnet_1.name
        cidr   = google_compute_subnetwork.private_subnet_1.ip_cidr_range
        region = google_compute_subnetwork.private_subnet_1.region
      }
      subnet_2_gke = {
        name             = google_compute_subnetwork.private_subnet_2.name
        cidr             = google_compute_subnetwork.private_subnet_2.ip_cidr_range
        region           = google_compute_subnetwork.private_subnet_2.region
        secondary_ranges = google_compute_subnetwork.private_subnet_2.secondary_ip_range
      }
    }
    expected_vs_terraformer = {
      expected_vpc        = "${var.name}-vpc"
      terraformer_vpc     = "ruh-ai-dev-vpc"
      matches             = "${var.name}-vpc" == "ruh-ai-dev-vpc"
    }
  }
}

# Service Networking Outputs
output "private_vpc_connection" {
  description = "The shared private VPC connection for Google-managed services"
  value       = google_service_networking_connection.private_vpc_connection.id
}

output "private_services_ip_range" {
  description = "The unified IP range for all Google-managed services"
  value = {
    name          = google_compute_global_address.private_services_ip.name
    address       = google_compute_global_address.private_services_ip.address
    prefix_length = google_compute_global_address.private_services_ip.prefix_length
    cidr          = "${google_compute_global_address.private_services_ip.address}/${google_compute_global_address.private_services_ip.prefix_length}"
  }
}
