# EKS Module

This module creates an Amazon EKS (Elastic Kubernetes Service) cluster with managed node groups.

## Features

- EKS cluster with Kubernetes version 1.28 or later
- Managed node group with configurable instance types and scaling
- CloudWatch Container Insights for monitoring
- Control plane logging (API, audit, authenticator)
- Private subnet deployment with public endpoint access
- Multi-AZ node distribution for high availability

## Resources Created

- `aws_eks_cluster` - EKS cluster
- `aws_eks_node_group` - Managed node group
- `aws_eks_addon` - CloudWatch Container Insights addon
- `aws_cloudwatch_log_group` - Log group for cluster logs

## Usage

```hcl
module "eks" {
  source = "./modules/eks"

  project_name           = "devsu-app"
  environment            = "production"
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnet_ids
  cluster_role_arn       = module.iam.eks_cluster_role_arn
  node_role_arn          = module.iam.eks_node_role_arn
  eks_node_instance_type = "t3.medium"
  eks_node_desired_size  = 2
  eks_node_min_size      = 2
  eks_node_max_size      = 5
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| project_name | Project name | string | - | yes |
| environment | Environment name | string | - | yes |
| vpc_id | VPC ID | string | - | yes |
| private_subnet_ids | List of private subnet IDs for EKS cluster | list(string) | - | yes |
| cluster_role_arn | ARN of the EKS cluster IAM role | string | - | yes |
| node_role_arn | ARN of the EKS node IAM role | string | - | yes |
| eks_node_instance_type | Instance type for EKS nodes | string | "t3.medium" | no |
| eks_node_desired_size | Desired number of EKS nodes | number | 2 | no |
| eks_node_min_size | Minimum number of EKS nodes | number | 2 | no |
| eks_node_max_size | Maximum number of EKS nodes | number | 5 | no |
| kubernetes_version | Kubernetes version for EKS cluster | string | "1.28" | no |

## Outputs

| Name | Description |
|------|-------------|
| cluster_id | EKS cluster ID |
| cluster_name | EKS cluster name |
| cluster_endpoint | EKS cluster endpoint |
| cluster_certificate_authority | EKS cluster certificate authority data |
| cluster_security_group_id | Security group ID attached to the EKS cluster |
| cluster_oidc_issuer_url | The URL on the EKS cluster OIDC Issuer |
| node_group_id | EKS node group ID |
| node_group_status | Status of the EKS node group |

## Requirements

- Terraform >= 1.5.0
- AWS Provider ~> 5.0
- VPC with private subnets
- IAM roles for EKS cluster and nodes

## Notes

- The cluster is deployed in private subnets for security
- Public endpoint access is enabled for kubectl access
- Control plane logging is enabled for API, audit, and authenticator logs
- CloudWatch Container Insights is enabled for monitoring
- Node group is distributed across all provided availability zones
- Logs are retained for 30 days
