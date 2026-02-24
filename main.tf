terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }

  backend "s3" {
    bucket         = "devsu-terraform-state"
    key            = "production/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "Terraform"
    }
  }
}

# VPC Module
module "vpc" {
  source = "./modules/vpc"

  project_name       = var.project_name
  environment        = var.environment
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
}

# IAM Module - Basic roles first (without OIDC provider)
module "iam" {
  source = "./modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

# EKS Module
module "eks" {
  source = "./modules/eks"

  project_name           = var.project_name
  environment            = var.environment
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnet_ids
  cluster_role_arn       = module.iam.eks_cluster_role_arn
  node_role_arn          = module.iam.eks_node_role_arn
  eks_node_instance_type = var.eks_node_instance_type
  eks_node_desired_size  = var.eks_node_desired_size
  eks_node_min_size      = var.eks_node_min_size
  eks_node_max_size      = var.eks_node_max_size

  depends_on = [module.vpc]
}

# ECR Module
module "ecr" {
  source = "./modules/ecr"

  repository_name    = "devsu-app"
  codebuild_role_arn = module.iam.codebuild_role_arn

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }

  depends_on = [module.iam]
}

# Secrets Manager Module (initial creation without RDS endpoint)
module "secrets" {
  source = "./modules/secrets"

  project_name  = var.project_name
  environment   = var.environment
  db_name       = var.db_name
  db_username   = var.db_username
  rds_endpoint  = "placeholder.rds.amazonaws.com" # Will be updated after RDS creation
  rds_port      = 5432
  pgadmin_email = var.pgadmin_email

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# RDS Module
module "rds" {
  source = "./modules/rds"

  project_name          = var.project_name
  environment           = var.environment
  private_subnet_ids    = module.vpc.private_subnet_ids
  rds_security_group_id = module.vpc.rds_security_group_id
  instance_class        = var.rds_instance_class
  allocated_storage     = var.rds_allocated_storage
  max_allocated_storage = var.rds_max_allocated_storage
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = module.secrets.rds_password

  depends_on = [module.vpc, module.secrets]
}

# Update RDS secret with actual endpoint after RDS creation
resource "null_resource" "update_rds_secret" {
  triggers = {
    rds_endpoint = module.rds.db_address
  }

  provisioner "local-exec" {
    command = <<-EOT
      aws secretsmanager put-secret-value \
        --secret-id ${module.secrets.rds_secret_id} \
        --secret-string '{"username":"${var.db_username}","password":"${module.secrets.rds_password}","host":"${module.rds.db_address}","port":${module.rds.db_port},"database":"${var.db_name}"}' \
        --region ${var.aws_region}
    EOT
  }

  depends_on = [module.rds, module.secrets]
}

# CI/CD Module
module "cicd" {
  source = "./modules/cicd"

  project_name          = var.project_name
  environment           = var.environment
  ecr_repository_url    = module.ecr.repository_url
  eks_cluster_name      = module.eks.cluster_name
  codebuild_role_arn    = module.iam.codebuild_role_arn
  codepipeline_role_arn = module.iam.codepipeline_role_arn
  github_owner          = var.github_owner
  github_repo           = var.github_repo
  github_branch         = var.github_branch
  aws_region            = var.aws_region

  depends_on = [module.eks, module.ecr]
}

# Kubernetes Provider Configuration
provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority)
  
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args = [
      "eks",
      "get-token",
      "--cluster-name",
      module.eks.cluster_name,
      "--region",
      var.aws_region
    ]
  }
}

# Helm Provider Configuration
provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority)
    
    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args = [
        "eks",
        "get-token",
        "--cluster-name",
        module.eks.cluster_name,
        "--region",
        var.aws_region
      ]
    }
  }
}

# Kubernetes Resources Module
module "kubernetes" {
  source = "./kubernetes"

  environment                            = var.environment
  project_name                           = var.project_name
  eks_cluster_name                       = module.eks.cluster_name
  pgadmin_secret_arn                     = module.secrets.pgadmin_secret_arn
  rds_secret_arn                         = module.secrets.rds_secret_arn
  aws_load_balancer_controller_role_arn  = module.iam_oidc.aws_load_balancer_controller_role_arn
  vpc_id                                 = module.vpc.vpc_id
  aws_region                             = var.aws_region

  depends_on = [module.eks, module.secrets, module.iam_oidc]
}

# IAM OIDC Module - Created after EKS cluster
module "iam_oidc" {
  source = "./modules/iam-oidc"

  project_name        = var.project_name
  environment         = var.environment
  eks_oidc_issuer_url = module.eks.cluster_oidc_issuer_url

  depends_on = [module.eks]
}

