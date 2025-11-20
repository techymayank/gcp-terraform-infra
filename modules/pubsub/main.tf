# Pub/Sub Topics - Direct configuration matching existing infrastructure
# resource "google_pubsub_topic" "container_analysis_notes_v1" {
#   name    = "container-analysis-notes-v1"
#   project = var.gcp_project
# }

# resource "google_pubsub_topic" "container_analysis_notes_v1beta1" {
#   name    = "container-analysis-notes-v1beta1"
#   project = var.gcp_project
# }

# resource "google_pubsub_topic" "container_analysis_occurrences_v1" {
#   name    = "container-analysis-occurrences-v1"
#   project = var.gcp_project
# }

# resource "google_pubsub_topic" "container_analysis_occurrences_v1beta1" {
#   name    = "container-analysis-occurrences-v1beta1"
#   project = var.gcp_project
# }

resource "google_pubsub_topic" "mcp_deployment" {
  name    = "mcp-deployment"
  project = var.gcp_project
}

resource "google_pubsub_topic" "sql_backup_pubsub" {
  name    = "sql-backup-pubsub-${var.environment}"
  project = var.gcp_project
}

resource "google_pubsub_topic" "gmail-notifications" {
  name    = "gmail-notifications-${var.environment}"
  project = var.gcp_project
}

# Pub/Sub Subscription
resource "google_pubsub_subscription" "mcp_deployment_subscription" {
  name                         = "mcp-deployment-subscription-${var.environment}"
  topic                        = google_pubsub_topic.mcp_deployment.name
  project                      = var.gcp_project
  ack_deadline_seconds         = 10
  enable_exactly_once_delivery = false
  enable_message_ordering      = false
  message_retention_duration   = "604800s"
  retain_acked_messages        = false

  expiration_policy {
    ttl = ""
  }
}

# Pub/Sub Subscription for gmail-notifications (push)
resource "google_pubsub_subscription" "gmail_notifications_push" {
  name    = "gmail-notifications-sub"
  topic   = google_pubsub_topic.gmail-notifications.name
  project = var.gcp_project

  push_config {
    push_endpoint = "https://trigger-api.ruh.ai/api/v1/webhooks/gmail"
  }
  expiration_policy {
    ttl = ""
  }
}
