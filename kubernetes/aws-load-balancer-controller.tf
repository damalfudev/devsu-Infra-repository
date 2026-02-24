# AWS Load Balancer Controller Helm Chart Installation
# This resource installs the AWS Load Balancer Controller in the EKS cluster
# The controller manages ALB and NLB resources based on Kubernetes Ingress and Service resources

# Create service account for AWS Load Balancer Controller
resource "kubernetes_service_account" "aws_load_balancer_controller" {
  metadata {
    name      = "aws-load-balancer-controller"
    namespace = "kube-system"
    labels = {
      "app.kubernetes.io/name"       = "aws-load-balancer-controller"
      "app.kubernetes.io/component"  = "controller"
      "app.kubernetes.io/managed-by" = "terraform"
    }
    annotations = {
      "eks.amazonaws.com/role-arn" = var.aws_load_balancer_controller_role_arn
    }
  }

  depends_on = [var.eks_cluster_name]
}

# Install AWS Load Balancer Controller via Helm
resource "helm_release" "aws_load_balancer_controller" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  namespace  = "kube-system"
  version    = "1.6.2"

  set {
    name  = "clusterName"
    value = var.eks_cluster_name
  }

  set {
    name  = "serviceAccount.create"
    value = "false"
  }

  set {
    name  = "serviceAccount.name"
    value = kubernetes_service_account.aws_load_balancer_controller.metadata[0].name
  }

  set {
    name  = "region"
    value = var.aws_region
  }

  set {
    name  = "vpcId"
    value = var.vpc_id
  }

  # Enable Shield addon
  set {
    name  = "enableShield"
    value = "true"
  }

  # Enable WAF addon
  set {
    name  = "enableWaf"
    value = "true"
  }

  # Enable WAFv2 addon
  set {
    name  = "enableWafv2"
    value = "true"
  }

  # Configure controller to watch all namespaces
  set {
    name  = "watchNamespace"
    value = ""
  }

  # Set log level
  set {
    name  = "logLevel"
    value = "info"
  }

  depends_on = [
    kubernetes_service_account.aws_load_balancer_controller
  ]
}
