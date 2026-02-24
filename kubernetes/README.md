# Kubernetes Resources Module

This module manages Kubernetes resources for the Devsu application deployment.

## Resources Created

### Namespace
- `devsu-app`: Main namespace for all application resources

### AWS Load Balancer Controller
- Helm chart installation in `kube-system` namespace
- Service account with IRSA (IAM Roles for Service Accounts) configuration
- Configured to watch all namespaces for Ingress resources
- Enabled addons: Shield, WAF, and WAFv2
- Automatically provisions ALB/NLB based on Kubernetes Ingress resources

### Secrets
- `pgadmin-secret`: PgAdmin credentials synced from AWS Secrets Manager
  - Contains: `PGADMIN_DEFAULT_EMAIL`, `PGADMIN_DEFAULT_PASSWORD`
- `rds-credentials`: RDS database credentials synced from AWS Secrets Manager (to be implemented)

## Usage

This module is automatically invoked from the root Terraform configuration after the EKS cluster and Secrets Manager resources are created.

### Variables

- `environment`: Environment name (e.g., production, staging)
- `project_name`: Project name for resource naming
- `eks_cluster_name`: Name of the EKS cluster (used for dependency management)
- `pgadmin_secret_arn`: ARN of the PgAdmin credentials in AWS Secrets Manager
- `rds_secret_arn`: ARN of the RDS credentials in AWS Secrets Manager
- `aws_load_balancer_controller_role_arn`: ARN of the IAM role for AWS Load Balancer Controller (IRSA)
- `vpc_id`: VPC ID where the EKS cluster is deployed
- `aws_region`: AWS region where resources are deployed

## Kubernetes Manifests

The actual Kubernetes deployment manifests are located in `devsu-demo-devops-nodejs/k8s/`:

- `pgadmin.yaml`: PgAdmin deployment, service, and configuration
- `app.yaml`: Application deployment and service
- Other supporting resources

These manifests reference the secrets created by this Terraform module.

## Dependencies

- EKS cluster must be created and accessible
- AWS Secrets Manager secrets must exist
- Kubernetes and Helm providers must be configured
- IAM role for AWS Load Balancer Controller must be created with IRSA

## AWS Load Balancer Controller

The AWS Load Balancer Controller is installed via Helm chart and provides:

- Automatic ALB provisioning based on Kubernetes Ingress resources
- Native AWS integration with advanced ALB features
- Support for Shield, WAF, and WAFv2
- IP target type support for better performance
- Health check configuration via Ingress annotations

### Configuration

The controller is configured with:
- Cluster name and VPC ID for resource tagging
- IRSA role for AWS API access
- Watch all namespaces (empty watchNamespace)
- Shield, WAF, and WAFv2 addons enabled

## Notes

- Secrets are automatically synced from AWS Secrets Manager to Kubernetes
- The namespace is created first, then secrets are populated
- All resources are tagged with environment and project information
- AWS Load Balancer Controller uses IRSA for secure AWS API access without static credentials
