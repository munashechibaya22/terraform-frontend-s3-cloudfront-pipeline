# CodePipeline Module
# =============================================================================

# IAM Role for CodePipeline
resource "aws_iam_role" "codepipeline_role" {
  name = "${var.app}-codepipeline-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "codepipeline.amazonaws.com"
        }
      }
    ]
  })
}

# Least-privilege inline policy for CodePipeline
resource "aws_iam_role_policy" "codepipeline_policy" {
  name = "${var.app}-codepipeline-policy-${var.env}"
  role = aws_iam_role.codepipeline_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [

      # Allow access to CodeStar connections (GitHub)
      {
        Effect   = "Allow",
        Action   = ["codestar-connections:UseConnection"],
        Resource = var.connectionArn
      },

      # Allow access to artifacts bucket (e.g., ${var.bucket_name}-pipeline)
      {
        Effect = "Allow",
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject",
          "s3:GetBucketVersioning"
        ],
        Resource = [
          "arn:aws:s3:::*",

        ]
      },

      # Allow CodePipeline to trigger CodeBuild
      {
        Effect = "Allow",
        Action = [
          "codebuild:BatchGetBuilds",
          "codebuild:StartBuild"
        ],
        Resource = "*"
      },

      {
        "Effect" : "Allow",
        "Action" : [
          "cloudwatch:*",
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        "Resource" : "*"
      }
    ]
  })
}

# IAM Role for CodeBuild
resource "aws_iam_role" "codebuild_role" {
  name = "${var.app}-codebuild-role-${var.env}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "codebuild.amazonaws.com"
        }
      }
    ]
  })
}

# Least-privilege inline policy for CodeBuild
resource "aws_iam_role_policy" "codebuild_policy" {
  name = "${var.app}-codebuild-policy-${var.env}"
  role = aws_iam_role.codebuild_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # CloudWatch Logs
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:log-group:/aws/codebuild/${var.app}-build-${var.env}*"
      },

      # Artifacts bucket (build inputs/outputs)
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:GetObjectVersion",
          "s3:PutObject"
        ]
        Resource = [
          "${aws_s3_bucket.artifacts.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = ["s3:ListBucket"]
        Resource = [ aws_s3_bucket.artifacts.arn ]
      }
    ]
  })
}

# Data sources for more specific ARNs
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# CodeBuild Project
resource "aws_codebuild_project" "build" {
  name         = "${var.app}-build-${var.env}"
  service_role = aws_iam_role.codebuild_role.arn

  artifacts {
    type = "CODEPIPELINE"
  }
  

  environment {
    compute_type    = "BUILD_GENERAL1_SMALL"
    image           = "aws/codebuild/standard:7.0"
    type            = "LINUX_CONTAINER"
    privileged_mode = true
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec.yml"
  }
}

# S3 Bucket for CodePipeline artifacts
resource "aws_s3_bucket" "artifacts" {
  bucket = "${var.bucket_name}-pipeline-artifacts"

  tags = {
    Name        = "${var.bucket_name}-pipeline-artifacts"
    Environment = var.env
    Application = var.app
  }
}


# CodePipeline
resource "aws_codepipeline" "pipeline" {
  name     = "${var.app}-pipeline-${var.env}"
  role_arn = aws_iam_role.codepipeline_role.arn

  artifact_store {
    location = aws_s3_bucket.artifacts.bucket
    type     = "S3"
  }

  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["source_output"]

      configuration = {
        ConnectionArn    = var.connectionArn
        FullRepositoryId = var.full_repository_id
        BranchName       = var.git_branch
      }
    }
  }

  stage {
    name = "Build"

    action {
      name             = "Build"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      input_artifacts  = ["source_output"]
      output_artifacts = ["build_output"]
      version          = "1"

      configuration = {
        ProjectName = aws_codebuild_project.build.name


        EnvironmentVariables = jsonencode([

          {
            name  = "MODE"
            value = var.env
            type  = "PLAINTEXT"
          }
          ,
        {
          name  = "BACKEND_URL"
          value = var.backend_url
          type  = "PLAINTEXT"
        }
        ])
      }
    }
  }


  stage {
    name = "Deploy"

    action {
      name            = "DeployToS3"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "S3"
      input_artifacts = ["build_output"]
      version         = "1"

      configuration = {
        BucketName = var.bucket_name
        Extract    = "true"
      }
    }
  }
}