variable "repository_name" {
  description = "Name of the ECR repository"
  type        = string
  default     = "devsu-app"
}

variable "codebuild_role_arn" {
  description = "ARN of the CodeBuild IAM role for repository policy"
  type        = string
}

variable "tags" {
  description = "Tags to apply to ECR resources"
  type        = map(string)
  default     = {}
}
