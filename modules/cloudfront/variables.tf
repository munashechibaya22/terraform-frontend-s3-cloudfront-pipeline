# modules/cloudfront/variables.tf
variable "bucket_name" {
  description = "Name of the S3 bucket"
  type        = string
}

variable "cloudfront_description" {
  description = "Description for the CloudFront distribution"
  type        = string
}

variable "alternate_domain" {
  description = "Alternate domain name (CNAME) for the CloudFront distribution"
  type        = list(string)
}

variable "origin_access_identity" {
  description = "CloudFront origin access identity ID"
  type        = string
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN in us-east-1 for CloudFront distribution"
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

variable "s3_bucket_id" {
  description = "ID of the S3 bucket"
  type        = string
}

variable "s3_bucket_domain_name" {
  description = "Domain name of the S3 bucket"
  type        = string
}

variable "s3_bucket_regional_domain_name" {
  description = "Regional domain name of the S3 bucket"
  type        = string
}


variable "version_number" {
  description = "Version number"
  type        = string
}