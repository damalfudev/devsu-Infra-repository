# Outputs for Secrets Manager module

output "rds_secret_arn" {
  description = "ARN of the RDS credentials secret"
  value       = aws_secretsmanager_secret.rds_credentials.arn
}

output "rds_secret_id" {
  description = "ID of the RDS credentials secret"
  value       = aws_secretsmanager_secret.rds_credentials.id
}

output "rds_secret_name" {
  description = "Name of the RDS credentials secret"
  value       = aws_secretsmanager_secret.rds_credentials.name
}

output "rds_password" {
  description = "Generated RDS password (sensitive)"
  value       = random_password.rds_password.result
  sensitive   = true
}

output "pgadmin_secret_arn" {
  description = "ARN of the PgAdmin credentials secret"
  value       = aws_secretsmanager_secret.pgadmin_credentials.arn
}

output "pgadmin_secret_name" {
  description = "Name of the PgAdmin credentials secret"
  value       = aws_secretsmanager_secret.pgadmin_credentials.name
}

output "pgadmin_password" {
  description = "Generated PgAdmin password (sensitive)"
  value       = random_password.pgadmin_password.result
  sensitive   = true
}
