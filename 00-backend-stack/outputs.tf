output "state_bucket_id" {
  description = "ID do bucket S3 utilizado para armazenamento do state."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_arn" {
  description = "ARN do bucket S3 utilizado para armazenamento do state."
  value       = aws_s3_bucket.state.arn
}

output "state_bucket_region" {
  description = "Região da AWS onde o bucket S3 está localizado."
  value       = aws_s3_bucket.state.region
}