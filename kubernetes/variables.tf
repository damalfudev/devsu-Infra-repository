# Variables for Kubernetes resources

variable "environment" {
  description = "Environment name (e.g., production, staging)"
  type        = string
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
}

variable "eks_cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "pgadmin_secret_arn" {
  description = "ARN of the PgAdmin credentials secret in AWS Secrets Manager"
  type        = string
}

variable "rds_secret_arn" {
  description = "ARN of the RDS credentials secret in AWS Secrets Manager"
  type        = string
}

variable "aws_load_balancer_controller_role_arn" {
  description = "ARN of the IAM role for AWS Load Balancer Controller (IRSA)"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID where the EKS cluster is deployed"
  type        = string
}

variable "aws_region" {
  description = "AWS region where resources are deployed"
  type        = string
}
