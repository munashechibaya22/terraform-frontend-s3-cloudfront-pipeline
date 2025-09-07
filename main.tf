# main.tf (Root level)
provider "aws" {
  region = var.aws_region
}


module "s3" {
  source = "./modules/s3"
  
  bucket_name    = var.bucket_name
  env           = var.env
  app           = var.app
  version_number = var.version_number
}

module "codepipeline" {
  source = "./modules/codepipeline"
  
  full_repository_id = var.full_repository_id
  git_branch        = var.git_branch
  connectionArn     = var.connectionArn
  bucket_name       = var.bucket_name
  env              = var.env
  app              = var.app
  backend_url      = var.backend_url
  version_number   = var.version_number
  
  # Dependencies
  s3_bucket_arn = module.s3.bucket_arn
  s3_bucket_id  = module.s3.bucket_id
}

module "cloudfront" {
  source = "./modules/cloudfront"
  origin_access_identity    = var.origin_access_identity
  bucket_name               = var.bucket_name
  cloudfront_description    = var.cloudfront_description
  alternate_domain          = var.alternate_domain
  acm_certificate_arn       = var.acm_certificate_arn
  env                       = var.env
  app                       = var.app
  version_number            = var.version_number
  
  # Dependencies
  s3_bucket_id                    = module.s3.bucket_id
  s3_bucket_domain_name           = module.s3.bucket_domain_name
  s3_bucket_regional_domain_name  = module.s3.bucket_regional_domain_name
}

# S3 bucket policy created at root level to avoid circular dependency
resource "aws_s3_bucket_policy" "cloudfront_policy" {
  bucket = module.s3.bucket_id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid       = "AllowCloudFrontServicePrincipal",
        Effect    = "Allow",
        Principal = {
          Service = "cloudfront.amazonaws.com"
        },
        Action    = "s3:GetObject",
        Resource  = "${module.s3.bucket_arn}/*",
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = module.cloudfront.distribution_arn
          }
        }
      }
    ]
  })
}
