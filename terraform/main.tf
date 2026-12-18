terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Bucket and region are supplied at init time (see backend.hcl.example),
  # so the same code works locally and in the pipeline.
  backend "s3" {
    key          = "prestashop/terraform.tfstate"
    encrypt      = true
    use_lockfile = true # native S3 state locking, no DynamoDB table needed
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
      Stack     = "app"
    }
  }
}
