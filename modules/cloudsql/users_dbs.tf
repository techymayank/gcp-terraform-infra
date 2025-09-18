/*
resource "random_password" "cloudsql_master" {
  length           = 16
  special          = true
  override_special = "!@#$%&*()-_=+"
}
# Database
resource "google_sql_database" "sql_database" {
  name     = var.db_name
  instance = google_sql_database_instance.sql_instance.name
  project  = var.gcp_project
}

# Database User
# Commenting out postgres user creation - postgres is a system user that cannot be managed
resource "google_sql_user" "sql_user" {
  name     = var.db_user
  instance = google_sql_database_instance.sql_instance.name
  password = random_password.cloudsql_master.result
  project  = var.gcp_project
}

resource "google_secret_manager_secret" "cloudsql_master_password" {
  secret_id = "cloudsql-master-password"
  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "cloudsql_master_password_version" {
  secret      = google_secret_manager_secret.cloudsql_master_password.id
  secret_data = random_password.cloudsql_master.result
}
# Additional databases if needed
# resource "google_sql_database" "additional_databases" {
#   for_each = toset(var.additional_databases)
#   
#   name     = each.value
#   instance = google_sql_database_instance.sql_instance.name
#   project  = var.gcp_project
# }

# # Additional users if needed
# resource "google_sql_user" "additional_users" {
#   for_each = var.additional_users
#   
#   name     = each.key
#   instance = google_sql_database_instance.sql_instance.name
#   password = each.value
#   project  = var.gcp_project
# }
*/
