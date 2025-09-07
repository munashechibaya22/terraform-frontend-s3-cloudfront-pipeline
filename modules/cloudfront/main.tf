# =============================================================================
# CloudFront Module
# =============================================================================

# modules/cloudfront/main.tf
# IAM Role for CloudFront (if needed for custom origins)
resource "aws_iam_role" "cloudfront_role" {
  name = "${var.app}-cloudfront-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_cloudfront_distribution" "claxon_frontend" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = var.cloudfront_description
  default_root_object = "index.html"

  # aliases = var.alternate_domain

  origin {
    domain_name = var.s3_bucket_regional_domain_name
    origin_id   = "S3Origin"

    origin_access_control_id = var.origin_access_identity
  }

  default_cache_behavior {
    target_origin_id       = "S3Origin"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = [
      "GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"
    ]

    cached_methods = [
      "GET", "HEAD"
    ]

    compress = true

    forwarded_values {
      query_string = false

      headers = [
        "Authorization",
        "Origin",
        "Accept",
        "Access-Control-Request-Method",
        "Access-Control-Request-Headers"
      ]

      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 0
    max_ttl     = 0

    response_headers_policy_id = "60669652-455b-4ae9-85a4-c4c02393f86c"
  }

  viewer_certificate {
    cloudfront_default_certificate = true
    minimum_protocol_version       = "TLSv1.2_2021"
  }



  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  price_class  = "PriceClass_All"
  http_version = "http2"


  custom_error_response {
    error_code            = 403
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 0
  }

  custom_error_response {
    error_code            = 404
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 0
  }

  tags = {
    env     = var.env
    app     = var.app
    version = var.version_number
  }
}