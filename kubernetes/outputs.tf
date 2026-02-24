# Outputs for Kubernetes resources

output "namespace_name" {
  description = "Name of the application namespace"
  value       = kubernetes_namespace.devsu_app.metadata[0].name
}

output "aws_load_balancer_controller_service_account" {
  description = "Name of the AWS Load Balancer Controller service account"
  value       = kubernetes_service_account.aws_load_balancer_controller.metadata[0].name
}

output "aws_load_balancer_controller_namespace" {
  description = "Namespace where AWS Load Balancer Controller is installed"
  value       = helm_release.aws_load_balancer_controller.namespace
}

output "aws_load_balancer_controller_version" {
  description = "Version of the AWS Load Balancer Controller Helm chart"
  value       = helm_release.aws_load_balancer_controller.version
}

output "aws_load_balancer_controller_status" {
  description = "Status of the AWS Load Balancer Controller Helm release"
  value       = helm_release.aws_load_balancer_controller.status
}
