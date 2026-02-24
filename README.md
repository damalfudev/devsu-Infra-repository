# Devsu App - AWS Production Deployment

This directory contains Terraform configuration for deploying the Devsu Node.js application to AWS production environment with a complete CI/CD pipeline, EKS cluster, RDS PostgreSQL database, and comprehensive monitoring.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                          Developer Workflow                          │
│  Developer → GitHub/CodeCommit → CodePipeline → CodeBuild → EKS     │
└─────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│                            AWS Cloud (VPC)                           │
│                                                                       │
│  ┌──────────────────┐         ┌─────────────────────────────────┐  │
│  │  Public Subnets  │         │      Private Subnets            │  │
│  │                  │         │                                 │  │
│  │  • ALB           │────────▶│  • EKS Cluster (2-5 nodes)     │  │
│  │  • NAT Gateway   │         │    - Application Pods (2-10)    │  │
│  │                  │         │    - PgAdmin Pod                │  │
│  └──────────────────┘         │    - Load Balancer Controller   │  │
│                                │                                 │  │
│                                │  • RDS PostgreSQL (Multi-AZ)    │  │
│                                │    - Primary + Standby          │  │
│                                └─────────────────────────────────┘  │
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │  Supporting Services                                          │  │
│  │  • ECR (Container Registry)  • Secrets Manager               │  │
│  │  • CloudWatch Logs/Metrics   • IAM Roles                     │  │
│  └──────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## Prerequisites

Before you begin, ensure you have the following installed and configured:

### Required Tools

- **[Terraform](https://www.terraform.io/downloads.html) >= 1.5.0**
  ```bash
  terraform --version
  ```

- **[AWS CLI](https://aws.amazon.com/cli/) >= 2.0**
  ```bash
  aws --version
  ```

- **[kubectl](https://kubernetes.io/docs/tasks/tools/) >= 1.28**
  ```bash
  kubectl version --client
  ```

- **[Git](https://git-scm.com/downloads)**
  ```bash
  git --version
  ```

### AWS Account Requirements

- AWS account with appropriate permissions to create:
  - VPC, Subnets, Internet Gateway, NAT Gateway
  - EKS cluster and node groups
  - RDS PostgreSQL instance
  - ECR repository
  - CodePipeline and CodeBuild projects
  - IAM roles and policies
  - Secrets Manager secrets
  - CloudWatch log groups

- AWS CLI configured with credentials:
  ```bash
  aws configure
  # Enter your AWS Access Key ID, Secret Access Key, and default region
  ```

- Verify AWS credentials:
  ```bash
  aws sts get-caller-identity
  ```

### GitHub/CodeCommit Setup

- GitHub repository with the application code
- GitHub personal access token with `repo` permissions (for CodePipeline)
  - Generate at: https://github.com/settings/tokens
  - Required scopes: `repo`, `admin:repo_hook`

## Initial Setup

### Step 1: Create S3 Bucket and DynamoDB Table for Terraform State

Before running Terraform, you need to create the S3 bucket and DynamoDB table for state management:

```bash
# Create S3 bucket for Terraform state
aws s3api create-bucket \
  --bucket devsu-terraform-state \
  --region us-east-1

# Enable versioning on the bucket
aws s3api put-bucket-versioning \
  --bucket devsu-terraform-state \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket devsu-terraform-state \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```

### Step 2: Configure Variables

Copy the example variables file and update with your values:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and update the following required variables:

```hcl
# AWS Configuration
aws_region         = "us-east-1"
environment        = "production"
project_name       = "devsu-app"

# VPC Configuration
vpc_cidr           = "10.0.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

# EKS Configuration
eks_node_instance_type = "t3.medium"
eks_node_desired_size  = 2
eks_node_min_size      = 2
eks_node_max_size      = 5

# RDS Configuration
rds_instance_class     = "db.t3.micro"
rds_allocated_storage  = 20
db_name                = "devsu_app"
db_username            = "postgres"

# GitHub Configuration (for CI/CD)
github_owner   = "your-github-username"
github_repo    = "your-repo-name"
github_branch  = "main"

# PgAdmin Configuration
pgadmin_email = "admin@example.com"
```

**Important:** Never commit `terraform.tfvars` to version control as it contains sensitive information.

## Deployment

### Step 1: Initialize Terraform

Initialize Terraform to download required providers and configure the backend:

```bash
cd terraform
terraform init
```

Expected output:
```
Initializing the backend...
Initializing modules...
Initializing provider plugins...
Terraform has been successfully initialized!
```

### Step 2: Validate Configuration

Validate the Terraform configuration for syntax errors:

```bash
terraform validate
```

### Step 3: Plan the Deployment

Generate and review an execution plan:

```bash
terraform plan -out=tfplan
```

This command will:
- Show all resources that will be created
- Display any changes to existing resources
- Estimate costs (if using cost estimation tools)

Review the plan carefully to ensure:
- All expected resources are included
- No unexpected deletions or modifications
- Resource configurations match requirements

### Step 4: Apply the Configuration

Apply the Terraform configuration to create all AWS resources:

```bash
terraform apply tfplan
```

This process will take approximately 15-20 minutes and will create:
- VPC with public and private subnets across 3 AZs
- EKS cluster with managed node groups
- RDS PostgreSQL Multi-AZ instance
- ECR repository
- Secrets Manager secrets
- IAM roles and policies
- CodePipeline and CodeBuild projects
- AWS Load Balancer Controller (via Helm)
- Kubernetes resources (namespace, deployments, services, ingress)

**Note:** The first deployment may take longer as AWS provisions the infrastructure.

### Step 5: Save Terraform Outputs

After successful deployment, save important outputs:

```bash
terraform output > outputs.txt
```

Key outputs include:
- EKS cluster name and endpoint
- RDS endpoint
- ECR repository URL
- VPC and subnet IDs

## Post-Deployment Configuration

### Step 1: Configure kubectl

After the EKS cluster is created, configure kubectl to access it:

```bash
aws eks update-kubeconfig --name devsu-app-production-cluster --region us-east-1
```

Verify the configuration:

```bash
kubectl config current-context
# Should show: arn:aws:eks:us-east-1:ACCOUNT_ID:cluster/devsu-app-production-cluster
```

### Step 2: Verify Cluster Resources

Check that all Kubernetes resources are running:

```bash
# Check cluster nodes
kubectl get nodes
# Expected: 2-5 nodes in Ready state

# Check all namespaces
kubectl get namespaces
# Expected: devsu-app namespace exists

# Check pods in devsu-app namespace
kubectl get pods -n devsu-app
# Expected: devsu-app pods and pgadmin pod running

# Check services
kubectl get svc -n devsu-app
# Expected: devsu-app-service and pgadmin-service

# Check ingress
kubectl get ingress -n devsu-app
# Expected: devsu-app-ingress with ALB address
```

### Step 3: Wait for Load Balancer Provisioning

The AWS Load Balancer Controller will provision an ALB. This may take 3-5 minutes:

```bash
# Watch ingress status
kubectl get ingress -n devsu-app -w

# Check ALB creation in AWS Console or CLI
aws elbv2 describe-load-balancers --region us-east-1
```

### Step 4: Verify Application Health

Once the ALB is provisioned, test the health endpoint:

```bash
# Get ALB DNS name
ALB_DNS=$(kubectl get ingress -n devsu-app -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')

# Test health endpoint
curl http://$ALB_DNS/health

# Expected response: {"status":"ok"}
```

## Accessing the Application

### Get the Application URL

After deployment, get the ALB DNS name:

```bash
# Get ALB DNS from ingress
kubectl get ingress -n devsu-app

# Or use this command to extract just the hostname
ALB_DNS=$(kubectl get ingress -n devsu-app -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
echo "Application URL: http://$ALB_DNS"
```

### Application Endpoints

The application is accessible at the following endpoints:

#### API Endpoints

- **Health Check:** `http://<ALB-DNS>/health`
  ```bash
  curl http://$ALB_DNS/health
  ```

- **List Users:** `http://<ALB-DNS>/api/users`
  ```bash
  curl http://$ALB_DNS/api/users
  ```

- **Get User by ID:** `http://<ALB-DNS>/api/users/:id`
  ```bash
  curl http://$ALB_DNS/api/users/1
  ```

- **Create User:** `http://<ALB-DNS>/api/users` (POST)
  ```bash
  curl -X POST http://$ALB_DNS/api/users \
    -H "Content-Type: application/json" \
    -d '{"name":"John Doe","dni":"12345678"}'
  ```

#### PgAdmin Access

- **PgAdmin URL:** `http://<ALB-DNS>/pgadmin`
  - Open in browser: `http://<ALB-DNS>/pgadmin`
  - Login credentials are stored in AWS Secrets Manager

To retrieve PgAdmin credentials:

```bash
# Get PgAdmin secret ARN from Terraform output
PGADMIN_SECRET_ARN=$(terraform output -raw pgadmin_secret_arn)

# Retrieve credentials
aws secretsmanager get-secret-value \
  --secret-id $PGADMIN_SECRET_ARN \
  --query SecretString \
  --output text | jq -r '.email, .password'
```

#### Connecting to RDS from PgAdmin

Once logged into PgAdmin:

1. Click "Add New Server"
2. General tab:
   - Name: `Devsu Production DB`
3. Connection tab:
   - Host: Get from Secrets Manager or Terraform output
   - Port: `5432`
   - Database: `devsu_app`
   - Username: `postgres`
   - Password: Get from Secrets Manager

```bash
# Get RDS connection details
RDS_SECRET_ARN=$(terraform output -raw rds_secret_arn)
aws secretsmanager get-secret-value \
  --secret-id $RDS_SECRET_ARN \
  --query SecretString \
  --output text | jq '.'
```

## CI/CD Pipeline

### How the Pipeline Works

The CI/CD pipeline automatically builds, tests, and deploys the application when code is pushed to the main branch.

**Pipeline Stages:**

1. **Source Stage:** Fetches code from GitHub/CodeCommit
2. **Build Stage:** Runs CodeBuild project with the following phases:
   - **Pre-build:** Install dependencies, run unit tests, ESLint, check code coverage (70% minimum)
   - **Build:** Build Docker image, tag with commit SHA, scan for vulnerabilities with Trivy
   - **Post-build:** Push image to ECR, update Kubernetes deployment, apply to EKS cluster

### Triggering the Pipeline

The pipeline is automatically triggered when:

- Code is pushed to the `main` branch
- A pull request is merged to `main`

**Manual Trigger:**

You can also manually trigger the pipeline from AWS Console:

1. Go to AWS CodePipeline console
2. Select `devsu-app-pipeline`
3. Click "Release change"

Or via AWS CLI:

```bash
aws codepipeline start-pipeline-execution \
  --name devsu-app-pipeline \
  --region us-east-1
```

### Monitoring Pipeline Execution

**View Pipeline Status:**

```bash
# Get latest pipeline execution status
aws codepipeline get-pipeline-state \
  --name devsu-app-pipeline \
  --region us-east-1
```

**View CodeBuild Logs:**

```bash
# List recent builds
aws codebuild list-builds-for-project \
  --project-name devsu-app-build \
  --region us-east-1

# Get build logs (replace BUILD_ID with actual ID)
aws codebuild batch-get-builds \
  --ids <BUILD_ID> \
  --region us-east-1
```

**View Logs in CloudWatch:**

```bash
# Stream CodeBuild logs
aws logs tail /aws/codebuild/devsu-app-build --follow
```

### Pipeline Quality Gates

The pipeline includes several quality gates that must pass:

1. **Unit Tests:** All tests must pass (npm test)
2. **Code Coverage:** Minimum 70% coverage required
3. **Static Analysis:** ESLint must pass with no errors
4. **Vulnerability Scan:** No critical or high severity vulnerabilities
5. **Deployment Health:** Kubernetes deployment must roll out successfully

If any gate fails, the pipeline stops and no deployment occurs.

### Viewing Build Artifacts

Build artifacts (test reports, coverage reports, scan results) are stored in S3:

```bash
# List artifacts
aws s3 ls s3://devsu-app-pipeline-artifacts/ --recursive

# Download specific artifact
aws s3 cp s3://devsu-app-pipeline-artifacts/path/to/artifact ./
```

## Rollback Procedures

### Application Rollback

If a deployment causes issues, you can rollback to the previous version.

#### Method 1: Kubernetes Rollback (Fastest)

```bash
# View deployment history
kubectl rollout history deployment/devsu-app -n devsu-app

# Rollback to previous version
kubectl rollout undo deployment/devsu-app -n devsu-app

# Rollback to specific revision
kubectl rollout undo deployment/devsu-app -n devsu-app --to-revision=2

# Check rollback status
kubectl rollout status deployment/devsu-app -n devsu-app

# Verify pods are running
kubectl get pods -n devsu-app
```

#### Method 2: Redeploy Previous Image

```bash
# List ECR images to find previous version
aws ecr describe-images \
  --repository-name devsu-app \
  --region us-east-1 \
  --query 'sort_by(imageDetails,& imagePushedAt)[-5:]' \
  --output table

# Update deployment with previous image tag
kubectl set image deployment/devsu-app \
  devsu-app=<ECR_REPO_URL>:<PREVIOUS_TAG> \
  -n devsu-app

# Monitor rollout
kubectl rollout status deployment/devsu-app -n devsu-app
```

#### Method 3: Revert Git Commit and Redeploy

```bash
# Revert the problematic commit
git revert <COMMIT_SHA>
git push origin main

# Pipeline will automatically deploy the reverted version
```

### Infrastructure Rollback

If Terraform changes cause issues:

#### Rollback Terraform Changes

```bash
# View Terraform state history (if using versioned S3 backend)
aws s3api list-object-versions \
  --bucket devsu-terraform-state \
  --prefix production/terraform.tfstate

# Restore previous state version (use with caution!)
aws s3api get-object \
  --bucket devsu-terraform-state \
  --key production/terraform.tfstate \
  --version-id <VERSION_ID> \
  terraform.tfstate.backup

# Copy backup to current state
cp terraform.tfstate.backup terraform.tfstate

# Re-run terraform plan to see differences
terraform plan
```

#### Revert Terraform Code Changes

```bash
# Revert to previous Terraform configuration
git checkout <PREVIOUS_COMMIT> terraform/

# Plan and apply
terraform plan -out=tfplan
terraform apply tfplan
```

### Database Rollback

#### Restore from Automated Backup

```bash
# List available snapshots
aws rds describe-db-snapshots \
  --db-instance-identifier devsu-db \
  --region us-east-1

# Restore from snapshot (creates new instance)
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier devsu-db-restored \
  --db-snapshot-identifier <SNAPSHOT_ID> \
  --region us-east-1

# Update application to point to new database endpoint
# (Update Secrets Manager or Kubernetes secret)
```

#### Point-in-Time Recovery

```bash
# Restore to specific time (within backup retention period)
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier devsu-db \
  --target-db-instance-identifier devsu-db-restored \
  --restore-time 2024-01-15T10:00:00Z \
  --region us-east-1
```

## Monitoring and Troubleshooting

### CloudWatch Monitoring

#### View EKS Cluster Metrics

```bash
# Access CloudWatch Container Insights
# Go to AWS Console → CloudWatch → Container Insights → Performance monitoring

# Or use AWS CLI to query metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/EKS \
  --metric-name cluster_failed_node_count \
  --dimensions Name=ClusterName,Value=devsu-cluster \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-01T23:59:59Z \
  --period 3600 \
  --statistics Average \
  --region us-east-1
```

#### View Application Logs

```bash
# View application pod logs
kubectl logs -f deployment/devsu-app -n devsu-app

# View logs from all pods
kubectl logs -f -l app=devsu-app -n devsu-app

# View logs from specific pod
kubectl logs <POD_NAME> -n devsu-app

# View previous container logs (if pod restarted)
kubectl logs <POD_NAME> -n devsu-app --previous
```

#### View CloudWatch Logs

```bash
# List log groups
aws logs describe-log-groups --region us-east-1

# Tail application logs
aws logs tail /aws/containerinsights/devsu-cluster/application --follow

# Tail EKS cluster logs
aws logs tail /aws/eks/devsu-cluster/cluster --follow

# Tail RDS logs
aws logs tail /aws/rds/instance/devsu-db/postgresql --follow

# Query logs with filter
aws logs filter-log-events \
  --log-group-name /aws/containerinsights/devsu-cluster/application \
  --filter-pattern "ERROR" \
  --start-time $(date -u -d '1 hour ago' +%s)000
```

### Common Issues and Solutions

#### Issue 1: Pods Not Starting

**Symptoms:** Pods stuck in `Pending`, `CrashLoopBackOff`, or `ImagePullBackOff` state

**Diagnosis:**

```bash
# Check pod status
kubectl get pods -n devsu-app

# Describe pod for detailed information
kubectl describe pod <POD_NAME> -n devsu-app

# Check events
kubectl get events -n devsu-app --sort-by='.lastTimestamp'
```

**Solutions:**

- **ImagePullBackOff:** Check ECR permissions, verify image exists
  ```bash
  aws ecr describe-images --repository-name devsu-app --region us-east-1
  ```

- **CrashLoopBackOff:** Check application logs for errors
  ```bash
  kubectl logs <POD_NAME> -n devsu-app
  ```

- **Pending:** Check node resources
  ```bash
  kubectl describe nodes
  kubectl top nodes
  ```

#### Issue 2: Cannot Access Application via ALB

**Symptoms:** ALB returns 502/503 errors or connection timeout

**Diagnosis:**

```bash
# Check ingress status
kubectl describe ingress devsu-app-ingress -n devsu-app

# Check service endpoints
kubectl get endpoints -n devsu-app

# Check target group health in ALB
aws elbv2 describe-target-health \
  --target-group-arn <TARGET_GROUP_ARN> \
  --region us-east-1

# Check pod health
kubectl get pods -n devsu-app -o wide
```

**Solutions:**

- Verify pods are in `Running` state and passing readiness probes
- Check security groups allow traffic from ALB to EKS nodes
- Verify health check path is correct (`/health`)
- Check Load Balancer Controller logs:
  ```bash
  kubectl logs -n kube-system deployment/aws-load-balancer-controller
  ```

#### Issue 3: Database Connection Errors

**Symptoms:** Application logs show database connection failures

**Diagnosis:**

```bash
# Check RDS instance status
aws rds describe-db-instances \
  --db-instance-identifier devsu-db \
  --region us-east-1 \
  --query 'DBInstances[0].DBInstanceStatus'

# Check database credentials in Secrets Manager
RDS_SECRET_ARN=$(terraform output -raw rds_secret_arn)
aws secretsmanager get-secret-value \
  --secret-id $RDS_SECRET_ARN \
  --query SecretString \
  --output text

# Test connectivity from pod
kubectl exec -it <POD_NAME> -n devsu-app -- sh
# Inside pod:
nc -zv <RDS_ENDPOINT> 5432
```

**Solutions:**

- Verify RDS security group allows traffic from EKS node security group on port 5432
- Check RDS endpoint is correct in Secrets Manager
- Verify database credentials are correct
- Check RDS instance is in `available` state

#### Issue 4: High CPU/Memory Usage

**Symptoms:** Pods consuming excessive resources, frequent restarts

**Diagnosis:**

```bash
# Check resource usage
kubectl top pods -n devsu-app
kubectl top nodes

# Check HPA status
kubectl get hpa -n devsu-app

# View resource limits
kubectl describe pod <POD_NAME> -n devsu-app | grep -A 5 "Limits"
```

**Solutions:**

- Adjust resource limits in deployment:
  ```bash
  kubectl edit deployment devsu-app -n devsu-app
  ```
- Scale up node group if needed:
  ```bash
  # Update Terraform variables
  eks_node_max_size = 10
  terraform apply
  ```
- Review application code for memory leaks or inefficient queries

#### Issue 5: CI/CD Pipeline Failures

**Symptoms:** Pipeline fails at build or deploy stage

**Diagnosis:**

```bash
# Check pipeline status
aws codepipeline get-pipeline-state \
  --name devsu-app-pipeline \
  --region us-east-1

# View CodeBuild logs
aws logs tail /aws/codebuild/devsu-app-build --follow

# Check recent builds
aws codebuild list-builds-for-project \
  --project-name devsu-app-build \
  --region us-east-1
```

**Solutions:**

- **Test failures:** Fix failing tests in code
- **Coverage below threshold:** Add more tests
- **Vulnerability scan failures:** Update dependencies
  ```bash
  npm audit fix
  ```
- **Deployment failures:** Check kubectl permissions, verify cluster is accessible

#### Issue 6: Terraform State Lock

**Symptoms:** Terraform commands fail with "state locked" error

**Diagnosis:**

```bash
# Check DynamoDB for lock
aws dynamodb scan \
  --table-name terraform-state-lock \
  --region us-east-1
```

**Solutions:**

```bash
# Force unlock (use with caution!)
terraform force-unlock <LOCK_ID>

# If lock is stuck, delete from DynamoDB
aws dynamodb delete-item \
  --table-name terraform-state-lock \
  --key '{"LockID":{"S":"devsu-terraform-state/production/terraform.tfstate"}}' \
  --region us-east-1
```

### Health Check Commands

Run these commands to verify system health:

```bash
#!/bin/bash
# health-check.sh - Quick system health check

echo "=== Checking EKS Cluster ==="
kubectl get nodes
kubectl get pods -n devsu-app

echo -e "\n=== Checking Application Health ==="
ALB_DNS=$(kubectl get ingress -n devsu-app -o jsonpath='{.items[0].status.loadBalancer.ingress[0].hostname}')
curl -s http://$ALB_DNS/health | jq '.'

echo -e "\n=== Checking RDS Status ==="
aws rds describe-db-instances \
  --db-instance-identifier devsu-db \
  --query 'DBInstances[0].[DBInstanceStatus,MultiAZ,EngineVersion]' \
  --output table

echo -e "\n=== Checking Resource Usage ==="
kubectl top nodes
kubectl top pods -n devsu-app

echo -e "\n=== Checking HPA Status ==="
kubectl get hpa -n devsu-app

echo -e "\n=== Recent Events ==="
kubectl get events -n devsu-app --sort-by='.lastTimestamp' | tail -10
```

### Setting Up CloudWatch Alarms

Create alarms for critical metrics:

```bash
# High CPU alarm for EKS nodes
aws cloudwatch put-metric-alarm \
  --alarm-name devsu-eks-high-cpu \
  --alarm-description "Alert when EKS node CPU exceeds 80%" \
  --metric-name node_cpu_utilization \
  --namespace ContainerInsights \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2 \
  --dimensions Name=ClusterName,Value=devsu-cluster

# RDS high CPU alarm
aws cloudwatch put-metric-alarm \
  --alarm-name devsu-rds-high-cpu \
  --alarm-description "Alert when RDS CPU exceeds 80%" \
  --metric-name CPUUtilization \
  --namespace AWS/RDS \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2 \
  --dimensions Name=DBInstanceIdentifier,Value=devsu-db

# Application pod crash alarm
aws cloudwatch put-metric-alarm \
  --alarm-name devsu-app-pod-crashes \
  --alarm-description "Alert when pods are crashing" \
  --metric-name pod_number_of_container_restarts \
  --namespace ContainerInsights \
  --statistic Sum \
  --period 300 \
  --threshold 5 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 1 \
  --dimensions Name=ClusterName,Value=devsu-cluster Name=Namespace,Value=devsu-app
```

## Module Structure

The Terraform configuration is organized into reusable modules:

```
terraform/
├── main.tf                          # Root module - orchestrates all modules
├── variables.tf                     # Input variables
├── outputs.tf                       # Output values
├── terraform.tfvars.example         # Example variable values
├── terraform.tfvars                 # Actual values (gitignored)
│
├── modules/
│   ├── vpc/                         # VPC, subnets, NAT gateways, security groups
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── iam/                         # IAM roles and policies for EKS, CodePipeline, CodeBuild
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── ecr/                         # ECR repository for Docker images
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── secrets/                     # AWS Secrets Manager secrets
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── rds/                         # RDS PostgreSQL database
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── eks/                         # EKS cluster and managed node groups
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   └── cicd/                        # CodePipeline and CodeBuild
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
└── kubernetes/                      # Kubernetes resources deployed via Terraform
    ├── aws-load-balancer-controller.tf
    ├── main.tf
    ├── variables.tf
    └── outputs.tf
```

### Module Descriptions

- **vpc:** Creates VPC with public/private subnets across 3 AZs, Internet Gateway, NAT Gateways, route tables, and security groups
- **iam:** Defines IAM roles and policies for EKS cluster, node groups, Load Balancer Controller, CodePipeline, and CodeBuild
- **ecr:** Creates ECR repository with image scanning, encryption, and lifecycle policies
- **secrets:** Creates Secrets Manager secrets for RDS and PgAdmin credentials
- **rds:** Provisions RDS PostgreSQL Multi-AZ instance with automated backups and encryption
- **eks:** Creates EKS cluster with managed node groups, OIDC provider, and CloudWatch logging
- **cicd:** Sets up CodePipeline and CodeBuild for automated CI/CD
- **kubernetes:** Deploys Kubernetes resources including Load Balancer Controller, application deployments, services, and ingress

## Cleanup and Destruction

### Before Destroying Resources

1. **Backup Important Data:**
   ```bash
   # Create RDS snapshot
   aws rds create-db-snapshot \
     --db-instance-identifier devsu-db \
     --db-snapshot-identifier devsu-db-final-snapshot-$(date +%Y%m%d) \
     --region us-east-1
   
   # Export Kubernetes configurations
   kubectl get all -n devsu-app -o yaml > k8s-backup.yaml
   ```

2. **Save Terraform State:**
   ```bash
   terraform state pull > terraform-state-backup.json
   ```

### Destroy Infrastructure

To destroy all resources:

```bash
# Review what will be destroyed
terraform plan -destroy

# Destroy all resources
terraform destroy
```

**Important Notes:**

- This will delete ALL resources including the RDS database
- RDS deletion protection must be disabled first (set in Terraform)
- A final snapshot will be created automatically (if configured)
- The process takes 10-15 minutes
- S3 buckets and DynamoDB tables for Terraform state are NOT destroyed

### Manual Cleanup (if needed)

If Terraform destroy fails, you may need to manually delete resources:

```bash
# Delete EKS cluster
aws eks delete-cluster --name devsu-cluster --region us-east-1

# Delete RDS instance (skip final snapshot for testing)
aws rds delete-db-instance \
  --db-instance-identifier devsu-db \
  --skip-final-snapshot \
  --region us-east-1

# Delete ECR repository
aws ecr delete-repository \
  --repository-name devsu-app \
  --force \
  --region us-east-1

# Delete VPC (after all resources are deleted)
aws ec2 delete-vpc --vpc-id <VPC_ID> --region us-east-1
```

## Security Best Practices

### Secrets Management

- Never commit `terraform.tfvars` or any file containing secrets to version control
- Use AWS Secrets Manager for all sensitive data
- Rotate credentials regularly
- Use IAM roles instead of access keys where possible

### Network Security

- All application components run in private subnets
- RDS is only accessible from EKS security group
- Use security groups to restrict traffic to necessary ports only
- Enable VPC Flow Logs for network monitoring

### Access Control

- Use IAM roles with least privilege principle
- Enable MFA for AWS console access
- Use kubectl RBAC for Kubernetes access control
- Regularly audit IAM permissions

### Monitoring and Auditing

- Enable CloudTrail for API call logging
- Enable CloudWatch Container Insights
- Set up CloudWatch alarms for critical metrics
- Review security group rules regularly

## Cost Optimization

### Estimated Monthly Costs (us-east-1)

| Service | Configuration | Estimated Cost |
|---------|--------------|----------------|
| EKS Control Plane | 1 cluster | $73/month |
| EC2 Instances | 2x t3.medium | $60/month |
| RDS PostgreSQL | db.t3.micro Multi-AZ | $30/month |
| Application Load Balancer | 1 ALB | $20/month |
| NAT Gateway | 3 NAT Gateways | $96/month |
| ECR Storage | ~10 images | $1/month |
| Data Transfer | Estimated | $10/month |
| CloudWatch | Logs and metrics | $5/month |
| **Total** | | **~$295/month** |

### Cost Reduction Strategies

1. **Use Single NAT Gateway** (reduces HA but saves ~$64/month)
   ```hcl
   # In terraform.tfvars
   single_nat_gateway = true
   ```

2. **Use Spot Instances for EKS Nodes** (50-70% savings)
   ```hcl
   # In modules/eks/main.tf
   capacity_type = "SPOT"
   ```

3. **Right-size Resources**
   - Start with smaller instance types
   - Monitor actual usage and adjust
   - Use auto-scaling to scale down during low traffic

4. **Use Reserved Instances** (up to 40% savings for predictable workloads)

5. **Implement Auto-scaling**
   - HPA scales pods based on CPU/memory
   - Cluster Autoscaler scales nodes based on pod requirements

6. **Use VPC Endpoints** (reduce NAT Gateway data transfer costs)
   - Already configured for ECR and S3

## Maintenance and Operations

### Regular Maintenance Tasks

#### Weekly

- Review CloudWatch logs for errors
- Check application and infrastructure metrics
- Review security group rules
- Monitor costs in AWS Cost Explorer

#### Monthly

- Review and rotate credentials if needed
- Update dependencies (npm packages)
- Review and optimize resource usage
- Test backup and restore procedures
- Review CloudWatch alarms and adjust thresholds

#### Quarterly

- Update Kubernetes version (EKS)
- Update Terraform providers
- Review and update security policies
- Conduct disaster recovery drill
- Review and optimize costs

### Updating the Infrastructure

#### Update Application Code

Application updates are automatic via CI/CD pipeline:

1. Make code changes
2. Commit and push to main branch
3. Pipeline automatically builds, tests, and deploys

#### Update Terraform Configuration

To update infrastructure:

```bash
# Make changes to Terraform files
vim terraform/modules/eks/main.tf

# Plan changes
terraform plan -out=tfplan

# Review plan carefully
# Apply changes
terraform apply tfplan
```

#### Update Kubernetes Version

```bash
# Update EKS cluster version in Terraform
# In modules/eks/main.tf
cluster_version = "1.29"

# Apply changes
terraform plan -out=tfplan
terraform apply tfplan

# Update node group version (done automatically by Terraform)
```

#### Update Application Dependencies

```bash
# Update package.json
npm update

# Test locally
npm test

# Commit and push (triggers CI/CD)
git add package.json package-lock.json
git commit -m "Update dependencies"
git push origin main
```

## Disaster Recovery

### Backup Strategy

**Automated Backups:**
- RDS: Daily automated backups (7-day retention)
- Terraform State: S3 versioning enabled
- Application Code: Version controlled in GitHub

**Manual Backups:**
```bash
# Create RDS snapshot
aws rds create-db-snapshot \
  --db-instance-identifier devsu-db \
  --db-snapshot-identifier devsu-db-manual-$(date +%Y%m%d-%H%M%S)

# Backup Kubernetes resources
kubectl get all -n devsu-app -o yaml > k8s-backup-$(date +%Y%m%d).yaml
```

### Recovery Procedures

**Scenario 1: Application Failure**
- Use Kubernetes rollback (see Rollback Procedures section)
- RTO: 2-5 minutes

**Scenario 2: Database Failure**
- Multi-AZ automatic failover: 1-2 minutes
- Restore from snapshot: 10-20 minutes

**Scenario 3: Complete Region Failure**
- Deploy infrastructure in new region using Terraform
- Restore RDS from cross-region snapshot
- Update DNS to point to new region
- RTO: 1-2 hours

### Recovery Time Objectives

- **Application Failure:** RTO: 5 minutes, RPO: 0 (no data loss)
- **Database Failure:** RTO: 2 minutes, RPO: 0 (Multi-AZ sync replication)
- **Region Failure:** RTO: 2 hours, RPO: 24 hours (daily backups)

## Support and Resources

### AWS Documentation

- [EKS User Guide](https://docs.aws.amazon.com/eks/latest/userguide/)
- [RDS User Guide](https://docs.aws.amazon.com/rds/latest/userguide/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS Load Balancer Controller](https://kubernetes-sigs.github.io/aws-load-balancer-controller/)

### Useful Commands Reference

```bash
# Terraform
terraform init                    # Initialize Terraform
terraform validate               # Validate configuration
terraform plan                   # Preview changes
terraform apply                  # Apply changes
terraform destroy                # Destroy all resources
terraform output                 # Show outputs
terraform state list             # List resources in state

# kubectl
kubectl get pods -n devsu-app                    # List pods
kubectl describe pod <POD> -n devsu-app          # Describe pod
kubectl logs -f <POD> -n devsu-app               # Stream logs
kubectl exec -it <POD> -n devsu-app -- sh        # Shell into pod
kubectl rollout restart deployment/devsu-app -n devsu-app  # Restart deployment
kubectl top pods -n devsu-app                    # Resource usage

# AWS CLI
aws eks update-kubeconfig --name devsu-cluster   # Configure kubectl
aws ecr get-login-password | docker login ...    # Login to ECR
aws rds describe-db-instances                    # List RDS instances
aws logs tail <LOG_GROUP> --follow               # Tail CloudWatch logs
```

### Getting Help

- Check CloudWatch logs for error messages
- Review Kubernetes events: `kubectl get events -n devsu-app`
- Check AWS Service Health Dashboard
- Review this documentation's Troubleshooting section

## Appendix

### Environment Variables

The application uses the following environment variables (configured automatically):

- `DATABASE_HOST`: RDS endpoint (from Secrets Manager)
- `DATABASE_PORT`: Database port (default: 5432)
- `DATABASE_NAME`: Database name (default: devsu_app)
- `DATABASE_USER`: Database username (from Secrets Manager)
- `DATABASE_PASSWORD`: Database password (from Secrets Manager)
- `PORT`: Application port (default: 8000)
- `NODE_ENV`: Environment (production)

### Terraform Variables Reference

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `aws_region` | AWS region | us-east-1 | No |
| `environment` | Environment name | production | No |
| `project_name` | Project name | devsu-app | No |
| `vpc_cidr` | VPC CIDR block | 10.0.0.0/16 | No |
| `availability_zones` | List of AZs | ["us-east-1a", "us-east-1b", "us-east-1c"] | No |
| `eks_node_instance_type` | EKS node instance type | t3.medium | No |
| `eks_node_desired_size` | Desired number of nodes | 2 | No |
| `eks_node_min_size` | Minimum number of nodes | 2 | No |
| `eks_node_max_size` | Maximum number of nodes | 5 | No |
| `rds_instance_class` | RDS instance class | db.t3.micro | No |
| `rds_allocated_storage` | RDS storage in GB | 20 | No |
| `db_name` | Database name | devsu_app | No |
| `db_username` | Database username | postgres | No |
| `github_owner` | GitHub username/org | - | Yes |
| `github_repo` | GitHub repository name | - | Yes |
| `github_branch` | GitHub branch | main | No |
| `pgadmin_email` | PgAdmin login email | - | Yes |

### Ports and Protocols

| Service | Port | Protocol | Access |
|---------|------|----------|--------|
| Application | 8000 | HTTP | Internal (via ALB) |
| PgAdmin | 80 | HTTP | Internal (via ALB) |
| ALB | 80 | HTTP | Public |
| RDS PostgreSQL | 5432 | TCP | Private (EKS only) |
| Kubernetes API | 443 | HTTPS | Private |

### Tags

All resources are tagged with:

- `Environment`: production
- `Project`: devsu-app
- `ManagedBy`: terraform

Additional tags can be added in `terraform.tfvars`.

---

**Last Updated:** 2026-02-24  
**Version:** 1.0.0  
**Maintained By:** DevOps Team
