output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "eks_cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS cluster endpoint"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_certificate_authority" {
  description = "EKS cluster certificate authority data"
  value       = module.eks.cluster_certificate_authority
  sensitive   = true
}

output "rds_endpoint" {
  description = "RDS endpoint"
  value       = module.rds.db_endpoint
}

output "rds_address" {
  description = "RDS address (hostname)"
  value       = module.rds.db_address
}

output "rds_port" {
  description = "RDS port"
  value       = module.rds.db_port
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr.repository_url
}

output "kubectl_config_command" {
  description = "Command to configure kubectl"
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.aws_region}"
}

output "rds_secret_arn" {
  description = "ARN of RDS credentials secret"
  value       = module.secrets.rds_secret_arn
}

output "pgadmin_secret_arn" {
  description = "ARN of PgAdmin credentials secret"
  value       = module.secrets.pgadmin_secret_arn
}

output "codepipeline_name" {
  description = "Name of the CodePipeline"
  value       = module.cicd.pipeline_name
}

output "codebuild_project_name" {
  description = "Name of the CodeBuild project"
  value       = module.cicd.codebuild_project_name
}

output "pipeline_artifacts_bucket" {
  description = "S3 bucket for pipeline artifacts"
  value       = module.cicd.artifacts_bucket_name
}

output "codestar_connection_arn" {
  description = "ARN of the CodeStar connection to GitHub"
  value       = module.cicd.codestar_connection_arn
}

output "codestar_connection_status" {
  description = "Status of the CodeStar connection (needs manual activation)"
  value       = module.cicd.codestar_connection_status
}

output "aws_load_balancer_controller_version" {
  description = "Version of the AWS Load Balancer Controller"
  value       = module.kubernetes.aws_load_balancer_controller_version
}

output "aws_load_balancer_controller_status" {
  description = "Status of the AWS Load Balancer Controller installation"
  value       = module.kubernetes.aws_load_balancer_controller_status
}

output "application_namespace" {
  description = "Kubernetes namespace for the application"
  value       = module.kubernetes.namespace_name
}

# ALB DNS name - Retrieved after Ingress is created
output "alb_dns_retrieval_command" {
  description = "Command to retrieve the ALB DNS name after Ingress is created"
  value       = "kubectl get ingress -n devsu-app -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}'"
}

output "eks_oidc_provider_arn" {
  description = "ARN of the EKS OIDC provider"
  value       = module.iam_oidc.eks_oidc_provider_arn
}

output "aws_load_balancer_controller_role_arn" {
  description = "ARN of the AWS Load Balancer Controller IAM role"
  value       = module.iam_oidc.aws_load_balancer_controller_role_arn
}

