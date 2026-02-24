# Variables for Secrets Manager module

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "environment" {
  description = "Environment name (e.g., production, staging)"
  type        = string
}

variable "db_name" {
  description = "Database name"
  type        = string
}

variable "db_username" {
  description = "Database username"
  type        = string
}

variable "rds_endpoint" {
  description = "RDS endpoint hostname"
  type        = string
}

variable "rds_port" {
  description = "RDS port number"
  type        = number
  default     = 5432
}

variable "pgadmin_email" {
  description = "PgAdmin default email"
  type        = string
  default     = "admin@example.com"
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
