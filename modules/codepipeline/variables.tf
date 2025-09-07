# modules/codepipeline/variables.tf
variable "full_repository_id" {
  description = "Full GitHub repository ID (e.g., org/repo)"
  type        = string
}

variable "git_branch" {
  description = "Git branch to be used"
  type        = string
}

variable "connectionArn" {
  description = "aws github connector ARN from aws"
  type        = string
}

variable "bucket_name" {
  description = "Name of the S3 bucket"
  type        = string
}

variable "env" {
  description = "Environment name"
  type        = string
}

variable "app" {
  description = "Application name"
  type        = string
}

variable "backend_url" {
  description = "Vite URL(Vite API URL)"
  type        = string
}

variable "version_number" {
  description = "Version number"
  type        = string
}

variable "s3_bucket_arn" {
  description = "ARN of the S3 bucket"
  type        = string
}

variable "s3_bucket_id" {
  description = "ID of the S3 bucket"
  type        = string
}
