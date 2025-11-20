resource "google_storage_bucket" "gcs_bucket" {
  name                        = var.bucket_name
  location                    = var.location
  storage_class               = var.storage_class
  labels                      = var.common_tags
  uniform_bucket_level_access = true


  cors {
    origin          = var.cors_origin
    method          = var.cors_method
    response_header = var.cors_response_header
    max_age_seconds = var.cors_max_age_seconds
  }

  versioning {
    enabled = false
  }

  # logging {
  #   log_bucket        = null
  #   log_object_prefix = null
  # }

  # website {
  #   main_page_suffix = null
  #   not_found_page   = null
  # }

  retention_policy {
    retention_period = var.retention_period
  }

}