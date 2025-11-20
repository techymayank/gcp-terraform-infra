resource "google_storage_bucket_iam_binding" "object_creator" {
  bucket = google_storage_bucket.gcs_bucket.name
  role   = "roles/storage.objectCreator"
  members = [
    "allUsers",
  ]
}

resource "google_storage_bucket_iam_binding" "object_viewer" {
  bucket = google_storage_bucket.gcs_bucket.name
  role   = "roles/storage.objectViewer"
  members = [
    "allUsers",
  ]
}