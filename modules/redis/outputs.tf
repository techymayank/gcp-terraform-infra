output "redis_instance_id" {
  description = "The ID of the Redis instance"
  value       = google_redis_instance.redis_instance.id
}

output "redis_instance_name" {
  description = "The name of the Redis instance"
  value       = google_redis_instance.redis_instance.name
}

output "redis_host" {
  description = "The IP address of the Redis instance"
  value       = google_redis_instance.redis_instance.host
}

output "redis_port" {
  description = "The port of the Redis instance"
  value       = google_redis_instance.redis_instance.port
}

output "redis_current_location_id" {
  description = "The current zone where the Redis instance is located"
  value       = google_redis_instance.redis_instance.current_location_id
}

output "redis_auth_string" {
  description = "AUTH string for the Redis instance (if auth is enabled)"
  value       = google_redis_instance.redis_instance.auth_string
  sensitive   = true
}

output "redis_server_ca_certs" {
  description = "Server CA certificates for the Redis instance"
  value       = google_redis_instance.redis_instance.server_ca_certs
  sensitive   = true
}

output "redis_configuration" {
  description = "Redis instance configuration summary"
  value = {
    name                    = google_redis_instance.redis_instance.name
    tier                    = google_redis_instance.redis_instance.tier
    memory_size_gb          = google_redis_instance.redis_instance.memory_size_gb
    redis_version           = google_redis_instance.redis_instance.redis_version
    auth_enabled            = google_redis_instance.redis_instance.auth_enabled
    transit_encryption_mode = google_redis_instance.redis_instance.transit_encryption_mode
    connect_mode            = google_redis_instance.redis_instance.connect_mode
    location_id             = google_redis_instance.redis_instance.location_id
    alternative_location_id = google_redis_instance.redis_instance.alternative_location_id
  }
}

output "debug_redis_info" {
  description = "Debug information for Redis configuration validation"
  value = {
    expected_name          = "${var.name}-redis"
    actual_name            = google_redis_instance.redis_instance.name
    existing_prod_instance = "ruh-ai-prod-redis"
    configuration_matches = {
      tier         = google_redis_instance.redis_instance.tier == "STANDARD_HA"
      memory       = google_redis_instance.redis_instance.memory_size_gb == 2
      version      = google_redis_instance.redis_instance.redis_version == "REDIS_7_2"
      auth         = google_redis_instance.redis_instance.auth_enabled == true
      connect_mode = google_redis_instance.redis_instance.connect_mode == "PRIVATE_SERVICE_ACCESS"
    }
  }
}

# output "redis_instance_private_ip" {
#   description = "The private IP address of the Redis instance"
#   value       = google_redis_instance.redis_instance.private_ip
# }
