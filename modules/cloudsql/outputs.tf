
# IP Address Outputs
output "sql_instance_public_ip" {
  description = "The public IP address of the Cloud SQL instance"
  value       = google_sql_database_instance.sql_instance.public_ip_address
}

output "sql_instance_private_ip" {
  description = "The private IP address of the Cloud SQL instance"
  value       = google_sql_database_instance.sql_instance.private_ip_address
}

output "sql_instance_name" {
  description = "The name of the Cloud SQL instance"
  value       = google_sql_database_instance.sql_instance.name
}

output "sql_instance_connection_name" {
  description = "The connection name of the Cloud SQL instance"
  value       = google_sql_database_instance.sql_instance.connection_name
}

# output "sql_database_name" {
#   description = "The name of the Cloud SQL database"
#   value       = google_sql_database.sql_database.name
# }

# Commented out since we're not managing the postgres user
# output "sql_user_name" {
#   description = "The name of the Cloud SQL user"
#   value       = google_sql_user.sql_user.name
# }


# Diagnostic output to validate CloudSQL configuration
output "debug_sql_info" {
  description = "Debug information for CloudSQL configuration validation"
  value = {
    instance_name     = google_sql_database_instance.sql_instance.name
    expected_name     = "${var.name}-sql-instance"
    database_version  = google_sql_database_instance.sql_instance.database_version
    region           = google_sql_database_instance.sql_instance.region
    tier             = google_sql_database_instance.sql_instance.settings[0].tier
    network_config   = {
      ipv4_enabled    = google_sql_database_instance.sql_instance.settings[0].ip_configuration[0].ipv4_enabled
      private_network = google_sql_database_instance.sql_instance.settings[0].ip_configuration[0].private_network
    }
    expected_vs_terraformer = {
      expected_instance      = "${var.name}-sql-instance"
      terraformer_instances  = ["arcadia-2-public", "ruh-ai-prod"]
      matches_any           = "${var.name}-sql-instance" == "arcadia-2-public" || "${var.name}-sql-instance" == "ruh-ai-prod"
    }
    # database_info = {
    #   database_name = google_sql_database.sql_database.name
    #   # user_name     = google_sql_user.sql_user.name  # Commented out - not managing postgres user
    # }
  }
}
