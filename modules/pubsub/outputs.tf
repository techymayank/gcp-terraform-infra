# Topic outputs
# output "container_analysis_notes_v1_id" {
#   description = "ID of container-analysis-notes-v1 topic"
#   value       = google_pubsub_topic.container_analysis_notes_v1.id
# }

# output "container_analysis_notes_v1beta1_id" {
#   description = "ID of container-analysis-notes-v1beta1 topic"
#   value       = google_pubsub_topic.container_analysis_notes_v1beta1.id
# }

# output "container_analysis_occurrences_v1_id" {
#   description = "ID of container-analysis-occurrences-v1 topic"
#   value       = google_pubsub_topic.container_analysis_occurrences_v1.id
# }

# output "container_analysis_occurrences_v1beta1_id" {
#   description = "ID of container-analysis-occurrences-v1beta1 topic"
#   value       = google_pubsub_topic.container_analysis_occurrences_v1beta1.id
# }

output "mcp_deployment_topic_id" {
  description = "ID of mcp-deployment topic"
  value       = google_pubsub_topic.mcp_deployment.id
}

output "sql_backup_pubsub_topic_id" {
  description = "ID of sql-backup-pubsub topic"
  value       = google_pubsub_topic.sql_backup_pubsub.id
}

output "gmail_notifications_topic_id" {
  description = "ID of gmail-notifications topic"
  value       = google_pubsub_topic.gmail-notifications.id
}

output "mcp_deployment_subscription_id" {
  description = "ID of mcp-deployment-subscription"
  value       = google_pubsub_subscription.mcp_deployment_subscription.id
}

output "gmail_notifications_push_subscription_id" {
  description = "ID of gmail-notifications push subscription"
  value       = google_pubsub_subscription.gmail_notifications_push.id
}

output "pubsub_summary" {
  description = "Summary of all Pub/Sub resources"
  value = {
    topics = [
      google_pubsub_topic.mcp_deployment.name,
      google_pubsub_topic.sql_backup_pubsub.name,
      google_pubsub_topic.gmail-notifications.name
    ]
    subscriptions = [
      google_pubsub_subscription.mcp_deployment_subscription.name,
      google_pubsub_subscription.gmail_notifications_push.name
    ]
  }
}
