# Shared definition for the security-groups component.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/security-groups"
}

dependency "network" {
  config_path = "${get_terragrunt_dir()}/../network"

  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    vpc_id   = "vpc-00000000000000000"
    vpc_cidr = "10.0.0.0/16"
  }
}

inputs = {
  vpc_id            = dependency.network.outputs.vpc_id
  vpc_cidr          = dependency.network.outputs.vpc_cidr
  vpn_allowed_cidrs = local.env_vars.vpn_allowed_cidrs
}
