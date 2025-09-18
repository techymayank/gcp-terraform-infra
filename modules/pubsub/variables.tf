variable "gcp_project" {
  description = "Project in which GCP Resources to be created"
  type        = string
}

# variable "name" {
#   description = "Name of the resources (not used in current implementation)"
#   type        = string
# }

# # Legacy variable kept for backward compatibility
# variable "topic_name" {
#   description = "DEPRECATED: Topics are now hardcoded to match existing infrastructure"
#   type        = string
#   default     = ""
# }