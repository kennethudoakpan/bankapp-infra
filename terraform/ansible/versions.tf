terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  backend "s3" {
    bucket       = "kenneth-bankapp-tfstate-876784288885-eu-west-3"
    key          = "ansible/terraform.tfstate"
    region       = "eu-west-3"
    profile      = "kenbankapp"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region  = var.region
  profile = var.aws_profile
  default_tags {
    tags = {
      Project   = var.project
      Owner     = "kenneth"
      ManagedBy = "terraform"
    }
  }
}

data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket  = "kenneth-bankapp-tfstate-876784288885-eu-west-3"
    key     = "network/terraform.tfstate"
    region  = "eu-west-3"
    profile = "kenbankapp"
  }
}

data "terraform_remote_state" "security" {
  backend = "s3"
  config = {
    bucket  = "kenneth-bankapp-tfstate-876784288885-eu-west-3"
    key     = "security/terraform.tfstate"
    region  = "eu-west-3"
    profile = "kenbankapp"
  }
}

data "terraform_remote_state" "bastion" {
  backend = "s3"
  config = {
    bucket  = "kenneth-bankapp-tfstate-876784288885-eu-west-3"
    key     = "bastion/terraform.tfstate"
    region  = "eu-west-3"
    profile = "kenbankapp"
  }
}
