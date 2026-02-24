# CI/CD Module

This module creates AWS CodePipeline and CodeBuild resources for automated CI/CD pipeline.

## Features

- **S3 Bucket**: Stores pipeline artifacts with versioning and encryption enabled
- **CodeBuild Project**: Builds Docker images, runs tests, performs security scanning, and deploys to EKS
- **CodePipeline**: Orchestrates the CI/CD workflow with source and build stages
- **CodeStar Connection**: Secure GitHub integration using GitHub Apps (replaces deprecated OAuth tokens)

## Resources Created

- `aws_s3_bucket.pipeline_artifacts`: S3 bucket for storing pipeline artifacts
- `aws_s3_bucket_versioning.pipeline_artifacts`: Enables versioning on artifacts bucket
- `aws_s3_bucket_server_side_encryption_configuration.pipeline_artifacts`: Encrypts artifacts at rest
- `aws_s3_bucket_public_access_block.pipeline_artifacts`: Blocks public access to artifacts
- `aws_codebuild_project.app`: CodeBuild project for building and deploying application
- `aws_cloudwatch_log_group.codebuild`: CloudWatch log group for CodeBuild logs
- `aws_codestarconnections_connection.github`: CodeStar connection for GitHub integration
- `aws_codepipeline.app`: CodePipeline for orchestrating CI/CD workflow

## CodeBuild Configuration

### Build Environment

- **Compute Type**: BUILD_GENERAL1_SMALL
- **Image**: aws/codebuild/standard:7.0
- **Privileged Mode**: Enabled (required for Docker builds)
- **Build Timeout**: 30 minutes

### Environment Variables

The following environment variables are automatically configured:

- `AWS_ACCOUNT_ID`: AWS account ID
- `AWS_DEFAULT_REGION`: AWS region
- `ECR_REPOSITORY_URI`: ECR repository URL for pushing images
- `EKS_CLUSTER_NAME`: EKS cluster name for deployment
- `IMAGE_TAG`: Docker image tag (default: latest, can be overridden in buildspec)

### Build Phases

The build process is defined in `buildspec.yml` in the application repository:

1. **pre_build**: Install dependencies, run tests, run linting, check coverage, login to ECR
2. **build**: Build Docker image, tag with commit SHA, scan for vulnerabilities
3. **post_build**: Push image to ECR, update Kubernetes deployment, apply to EKS

## CodePipeline Stages

### Stage 1: Source

- **Provider**: CodeStarSourceConnection (GitHub v2)
- **Trigger**: Automatic on push to specified branch via GitHub App
- **Output**: Source code artifact

### Stage 2: Build

- **Provider**: CodeBuild
- **Input**: Source code artifact
- **Output**: Build artifact (image info)

## GitHub Integration with CodeStar Connections

This module uses **CodeStar Connections** for GitHub integration, which is the recommended approach by AWS (replacing the deprecated OAuth token method).

### Setup Steps

1. Run `terraform apply` to create the infrastructure
2. The CodeStar connection will be created in a `PENDING` state
3. **Manual activation required**:
   - Go to AWS Console → Developer Tools → Settings → Connections
   - Find the connection (e.g., `devsu-app-production-github`)
   - Click "Update pending connection"
   - Click "Install a new app" or select an existing GitHub App
   - Authorize AWS to access your GitHub repository
   - Complete the connection setup
4. Once activated, the connection status will change to `AVAILABLE`
5. The pipeline will now automatically trigger on pushes to the configured branch

### Benefits of CodeStar Connections

- **More Secure**: Uses GitHub Apps instead of personal access tokens
- **No Token Management**: No need to rotate or manage OAuth tokens
- **Automatic Webhooks**: GitHub App automatically manages webhooks
- **Better Permissions**: Fine-grained repository access control
- **No Expiration**: Connection doesn't expire like tokens do
- **Audit Trail**: Better tracking of access and changes

## Usage

```hcl
module "cicd" {
  source = "./modules/cicd"

  project_name          = "devsu-app"
  environment           = "production"
  ecr_repository_url    = module.ecr.repository_url
  eks_cluster_name      = module.eks.cluster_name
  codebuild_role_arn    = module.iam.codebuild_role_arn
  codepipeline_role_arn = module.iam.codepipeline_role_arn
  github_owner          = "your-github-username"
  github_repo           = "your-repo-name"
  github_branch         = "main"
  github_token          = var.github_token
  aws_region            = "us-east-1"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| project_name | Project name | string | - | yes |
| environment | Environment name | string | - | yes |
| aws_region | AWS region | string | - | yes |
| ecr_repository_url | ECR repository URL | string | - | yes |
| eks_cluster_name | EKS cluster name | string | - | yes |
| codebuild_role_arn | ARN of the CodeBuild IAM role | string | - | yes |
| codepipeline_role_arn | ARN of the CodePipeline IAM role | string | - | yes |
| github_owner | GitHub repository owner | string | - | yes |
| github_repo | GitHub repository name | string | - | yes |
| github_branch | GitHub branch to track | string | main | no |

**Note**: `github_token` is no longer required with CodeStar Connections.

## Outputs

| Name | Description |
|------|-------------|
| pipeline_name | Name of the CodePipeline |
| pipeline_arn | ARN of the CodePipeline |
| codebuild_project_name | Name of the CodeBuild project |
| codebuild_project_arn | ARN of the CodeBuild project |
| artifacts_bucket_name | Name of the S3 bucket for pipeline artifacts |
| artifacts_bucket_arn | ARN of the S3 bucket for pipeline artifacts |
| codestar_connection_arn | ARN of the CodeStar connection to GitHub |
| codestar_connection_status | Status of the CodeStar connection (PENDING or AVAILABLE) |

## GitHub Connection Setup (Important!)

After running `terraform apply`, you **must** manually activate the CodeStar connection:

1. Get the connection ARN from Terraform outputs:
   ```bash
   terraform output codestar_connection_arn
   ```

2. Go to AWS Console:
   - Navigate to: Developer Tools → Settings → Connections
   - Or use this direct link format: `https://console.aws.amazon.com/codesuite/settings/connections`

3. Find your connection and click "Update pending connection"

4. Follow the prompts to:
   - Install the AWS Connector for GitHub app (if not already installed)
   - Authorize the app to access your repository
   - Complete the connection

5. Verify the connection status changes to `AVAILABLE`

Without completing this step, your pipeline will fail at the Source stage.

## Pipeline Execution

### Manual Trigger

```bash
aws codepipeline start-pipeline-execution \
  --name devsu-app-production-pipeline \
  --region us-east-1
```

### Automatic Trigger

The pipeline automatically triggers when code is pushed to the specified branch.

### Monitor Pipeline

```bash
# View pipeline status
aws codepipeline get-pipeline-state \
  --name devsu-app-production-pipeline \
  --region us-east-1

# View CodeBuild logs
aws logs tail /aws/codebuild/devsu-app-production-build --follow
```

## Troubleshooting

### Pipeline Fails at Source Stage

- Verify CodeStar connection is in `AVAILABLE` status (not `PENDING`)
- Check connection has access to the correct repository
- Verify repository and branch names are correct
- Ensure GitHub App is properly installed and authorized

### Pipeline Fails at Build Stage

- Check CodeBuild logs in CloudWatch
- Verify IAM role has necessary permissions
- Ensure buildspec.yml exists in repository root
- Check ECR repository exists and is accessible

### Build Succeeds but Deployment Fails

- Verify EKS cluster is accessible
- Check kubectl configuration in buildspec.yml
- Verify Kubernetes manifests are valid
- Check EKS node IAM role has necessary permissions

## Security Considerations

- CodeStar connection uses GitHub Apps (more secure than personal access tokens)
- S3 bucket has public access blocked
- S3 bucket uses server-side encryption
- CodeBuild logs are stored in CloudWatch with 30-day retention
- IAM roles follow principle of least privilege
- No sensitive tokens stored in Terraform state

## Cost Optimization

- CodeBuild uses BUILD_GENERAL1_SMALL compute type (cheapest option)
- CloudWatch logs have 30-day retention to control costs
- S3 bucket versioning can be disabled if not needed
- Consider using CodeBuild reserved capacity for frequent builds

## Dependencies

This module depends on:

- IAM module (for CodeBuild and CodePipeline roles)
- ECR module (for repository URL)
- EKS module (for cluster name)
