# Shared definition for the internet-facing ALB in front of the nginx tier.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/alb"
}

dependency "network" {
  config_path                             = "${get_terragrunt_dir()}/../network"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    vpc_id            = "vpc-00000000000000000"
    public_subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000002", "subnet-00000000000000003"]
  }
}

dependency "security_groups" {
  config_path                             = "${get_terragrunt_dir()}/../security-groups"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    alb_public_sg_id = "sg-00000000000000001"
  }
}

dependency "acm" {
  config_path                             = "${get_terragrunt_dir()}/../acm"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    certificate_arn = "arn:aws:acm:eu-central-1:000000000000:certificate/00000000-0000-0000-0000-000000000000"
  }
}

inputs = {
  vpc_id            = dependency.network.outputs.vpc_id
  subnet_ids        = dependency.network.outputs.public_subnet_ids
  security_group_id = dependency.security_groups.outputs.alb_public_sg_id
  internal          = false
  target_port       = 80
  health_check_path = "/healthz"
  enable_https      = local.env_vars.enable_https
  # Prefer a real ACM cert if the env supplies one; otherwise use the lab self-signed cert.
  certificate_arn = coalesce(local.env_vars.acm_certificate_arn, dependency.acm.outputs.certificate_arn)
}
