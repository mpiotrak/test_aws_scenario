# Root Terragrunt config. Every component includes this to inherit remote state,
# a generated AWS provider, and common inputs. Per-environment values come from
# each environment's env.hcl (read below), keeping the tree DRY.

locals {
  env_vars    = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  env         = local.env_vars.locals.env
  aws_region  = local.env_vars.locals.aws_region
  project     = "test-aws-scenario"
  name_prefix = "${local.project}-${local.env}"

  common_tags = {
    Project     = local.project
    Environment = local.env
    ManagedBy   = "terragrunt"
  }
}

########################################
# Remote state (S3, native lockfile)
########################################
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = local.env_vars.locals.state_bucket
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.aws_region
    encrypt      = true
    use_lockfile = true # native S3 locking (Terraform >= 1.10); no DynamoDB
  }
}

########################################
# Generated AWS provider
########################################
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "aws" {
      region = "${local.aws_region}"

      default_tags {
        tags = ${jsonencode(local.common_tags)}
      }
    }

    terraform {
      required_version = ">= 1.10"
      required_providers {
        aws = {
          source  = "hashicorp/aws"
          version = "~> 5.40"
        }
        tls = {
          source  = "hashicorp/tls"
          version = "~> 4.0"
        }
      }
    }
  EOF
}

# Common inputs available to every component.
inputs = {
  name_prefix = local.name_prefix
  tags        = local.common_tags
}
