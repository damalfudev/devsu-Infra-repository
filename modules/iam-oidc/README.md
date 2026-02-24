# IAM OIDC Module

This module creates IAM resources that depend on the EKS OIDC provider. It must be applied after the EKS cluster is created.

## Resources Created

- EKS OIDC Provider
- AWS Load Balancer Controller IAM Role (with IRSA)
- AWS Load Balancer Controller IAM Policy

## Usage

This module is automatically called from the root main.tf after the EKS cluster is created.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| project_name | Name of the project | string | n/a | yes |
| environment | Environment name | string | n/a | yes |
| eks_oidc_issuer_url | OIDC issuer URL from EKS cluster | string | n/a | yes |
| eks_oidc_thumbprint | Thumbprint for OIDC provider | string | "9e99a48a9960b14926bb7f3b02e22da2b0ab7280" | no |

## Outputs

| Name | Description |
|------|-------------|
| eks_oidc_provider_arn | ARN of the EKS OIDC provider |
| eks_oidc_provider_url | URL of the EKS OIDC provider |
| aws_load_balancer_controller_role_arn | ARN of the AWS Load Balancer Controller IAM role |
| aws_load_balancer_controller_role_name | Name of the AWS Load Balancer Controller IAM role |
