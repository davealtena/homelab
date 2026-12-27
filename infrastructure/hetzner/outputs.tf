output "s3_endpoint" {
  description = "S3 endpoint for kopiur's RepositoryReplication and the tofu backend."
  value       = local.s3_endpoint
}

output "kopiur_bucket" {
  value = minio_s3_bucket.kopiur.bucket
}

output "tofu_state_bucket" {
  value = minio_s3_bucket.tofu_state.bucket
}
