# modules/artifact_registry/variables.tf
# Variables for Artifact Registry module

variable "project_id" {
  description = "The GCP project ID"
  type        = string
}

variable "region" {
  description = "The region for the Artifact Registry repositories"
  type        = string
}

variable "repositories" {
  description = "List of repository names to create"
  type        = list(string)
  default = [
    "developer-ruh-ai",
    "mcp-server",
    "mcp-server-deployment",
    "ruh-ai",
    "ruh-catalyst",
    "ruh-cms",
    "ruh-common",
    "ruh-helm",
    "ruh-sdr",
    "ruh-servers",
    "voice-ruh-ai"
  ]
}

variable "format" {
  description = "The format of the repository (DOCKER, MAVEN, NPM, etc.)"
  type        = string
  default     = "DOCKER"
}

variable "immutable_tags" {
  description = "Whether tags are immutable within the repository"
  type        = bool
  default     = false
}

variable "enable_cleanup_policies" {
  description = "Whether to enable cleanup policies for the repositories"
  type        = bool
  default     = false
}

variable "cleanup_tag_state" {
  description = "The tag state for cleanup policy (TAGGED, UNTAGGED, ANY)"
  type        = string
  default     = "ANY"
}

variable "cleanup_older_than" {
  description = "Delete artifacts older than this duration (e.g., '30d' for 30 days)"
  type        = string
  default     = "30d"
}

variable "cleanup_tag_prefixes" {
  description = "Tag prefixes to match for cleanup policy"
  type        = list(string)
  default     = []
}

variable "common_labels" {
  description = "Common labels to apply to all resources"
  type        = map(string)
  default     = {}
}