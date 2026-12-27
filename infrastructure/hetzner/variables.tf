# --- Naming -----------------------------------------------------------------

variable "prefix" {
  description = "Prefix for globally-unique names (S3 bucket names are global per Hetzner location)."
  type        = string
  default     = "altena-homelab"
}

# --- Object Storage (ADR-0002) ------------------------------------------------

variable "object_storage_location" {
  description = "Hetzner Object Storage location: fsn1, nbg1 or hel1."
  type        = string
  default     = "nbg1"
}

variable "s3_admin_access_key" {
  description = "Access key of the S3 credential created once in the Hetzner Console. Supplied via TF_VAR_* from op run; never committed."
  type        = string
  sensitive   = true
}

variable "s3_admin_secret_key" {
  description = "Secret key matching s3_admin_access_key."
  type        = string
  sensitive   = true
}

variable "kopiur_retention_days" {
  description = "Safety net: expire noncurrent object versions after this many days. Kopia does its own retention; this only bounds the cost of deleted/overwritten blobs."
  type        = number
  default     = 30
}
