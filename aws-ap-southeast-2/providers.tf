terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Authenticated via the AWS CLI's default credential chain (environment vars,
# ~/.aws/credentials, SSO, etc.) — same account used for `aws sts get-caller-identity`.
# No access keys are hardcoded here.
provider "aws" {
  region = var.region
}

