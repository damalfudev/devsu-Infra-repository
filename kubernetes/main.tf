# Kubernetes resources for application deployment
# This file manages Kubernetes resources via Terraform

# Create namespace for the application
resource "kubernetes_namespace" "devsu_app" {
  metadata {
    name = "devsu-app"
    labels = {
      name        = "devsu-app"
      environment = var.environment
      managed-by  = "terraform"
    }
  }

  depends_on = [var.eks_cluster_name]
}
