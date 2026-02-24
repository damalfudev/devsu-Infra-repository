# Secrets Manager module for RDS and PgAdmin credentials

# Generate random password for RDS
resource "random_password" "rds_password" {
  length  = 32
  special = true
  # Exclude characters that might cause issues in connection strings
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Generate random password for PgAdmin
resource "random_password" "pgadmin_password" {
  length  = 24
  special = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# Create secret for RDS credentials
resource "aws_secretsmanager_secret" "rds_credentials" {
  name                    = "${var.project_name}-${var.environment}-rds-credentials"
  description             = "RDS PostgreSQL database credentials for ${var.project_name}"
  recovery_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-rds-credentials"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

# Store RDS credentials in secret
resource "aws_secretsmanager_secret_version" "rds_credentials" {
  secret_id = aws_secretsmanager_secret.rds_credentials.id
  secret_string = jsonencode({
    username = var.db_username
    password = random_password.rds_password.result
    host     = var.rds_endpoint
    port     = var.rds_port
    database = var.db_name
  })
}

# Create secret for PgAdmin credentials
resource "aws_secretsmanager_secret" "pgadmin_credentials" {
  name                    = "${var.project_name}-${var.environment}-pgadmin-credentials"
  description             = "PgAdmin credentials for ${var.project_name}"
  recovery_window_in_days = 7

  tags = merge(
    var.tags,
    {
      Name        = "${var.project_name}-${var.environment}-pgadmin-credentials"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

# Store PgAdmin credentials in secret
resource "aws_secretsmanager_secret_version" "pgadmin_credentials" {
  secret_id = aws_secretsmanager_secret.pgadmin_credentials.id
  secret_string = jsonencode({
    email    = var.pgadmin_email
    password = random_password.pgadmin_password.result
  })
}
