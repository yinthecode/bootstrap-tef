variable "region" {
  description = "AWS region for the state bucket."
  type        = string
  default     = "ap-southeast-2"
}

variable "bucket_name" {
  description = "Globally unique name of the Terraform state bucket."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket_name))
    error_message = "bucket_name must be 3-63 chars: lowercase letters, numbers, dots and hyphens."
  }
}

variable "noncurrent_version_expiration_days" {
  description = "Days after which noncurrent state object versions are deleted."
  type        = number
  default     = 90
}

variable "noncurrent_versions_to_keep" {
  description = "Number of newest noncurrent versions to retain regardless of age."
  type        = number
  default     = 10
}

variable "kms_key_arn" {
  description = "Optional KMS key ARN for SSE-KMS. When null, SSE-S3 (AES256) is used."
  type        = string
  default     = null
}

variable "force_destroy" {
  description = "Allow destroying the bucket while it still contains objects."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags applied to all resources."
  type        = map(string)
  default = {
    ManagedBy = "terraform"
    Purpose   = "terraform-state"
  }
}
