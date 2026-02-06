# provider.tf
provider "aws" {
  region = "ap-southeast-1" # Singapore
  
  default_tags {
    tags = {
      Project = "TMG-Cloud-Migration"
      Environment = "Dev-Sandbox"
    }
  }
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}