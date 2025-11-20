variable "bucket_name" {
  description = "The name of the GCS bucket"
  type        = string
}

variable "location" {
  description = "The location of the GCS bucket"
  type        = string
  default     = "US"
}

variable "storage_class" {
  description = "The storage class of the GCS bucket"
  type        = string
  default     = "STANDARD"
}

variable "lifecycle_age" {
  description = "The age in days after which objects are deleted"
  type        = number
  default     = 30
}
variable "retention_period" {
  description = "The retention period for objects in the GCS bucket, in seconds"
  type        = number
  default     = 604800 # 7 days
}
variable "cors_origin" {
  description = "The allowed origins for CORS"
  type        = list(string)
  default     = ["https://*.ruh.ai", "http://*.ruh.ai"]
}

variable "cors_method" {
  description = "The allowed methods for CORS"
  type        = list(string)
  default     = ["GET", "HEAD", "PUT", "OPTIONS"]
}

variable "cors_response_header" {
  description = "The allowed response headers for CORS"
  type        = list(string)
  default     = ["Content-Type", "Access-Control-Allow-Origin", "x-goog-meta-*"]
}

variable "cors_max_age_seconds" {
  description = "The maximum age for CORS preflight requests"
  type        = number
  default     = 3600
}

variable "common_tags" {
  description = "Common tags for resources"
  type        = map(string)
}