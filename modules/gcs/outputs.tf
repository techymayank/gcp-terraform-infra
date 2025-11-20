output "bucket_name" {
  description = "The name of the GCS bucket"
  value       = google_storage_bucket.gcs_bucket.name
}

output "bucket_self_link" {
  description = "The self-link of the GCS bucket"
  value       = google_storage_bucket.gcs_bucket.self_link
}

output "bucket_location" {
  description = "The location of the GCS bucket"
  value       = google_storage_bucket.gcs_bucket.location
}