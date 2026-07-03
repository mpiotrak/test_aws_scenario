output "cluster_endpoint" {
  description = "Writer endpoint of the cluster."
  value       = aws_rds_cluster.this.endpoint
}

output "reader_endpoint" {
  description = "Reader endpoint of the cluster."
  value       = aws_rds_cluster.this.reader_endpoint
}

output "port" {
  description = "Database port."
  value       = aws_rds_cluster.this.port
}

output "database_name" {
  description = "Initial database name."
  value       = aws_rds_cluster.this.database_name
}

output "master_user_secret_arn" {
  description = "ARN of the RDS-managed master credentials secret (grant app read access to this)."
  value       = try(aws_rds_cluster.this.master_user_secret[0].secret_arn, null)
}

output "kms_key_arn" {
  description = "ARN of the KMS key used for encryption at rest."
  value       = aws_kms_key.this.arn
}
