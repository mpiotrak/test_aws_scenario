# Shared definition for the network component across all environments.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/network"
}

inputs = {
  vpc_cidr           = local.env_vars.vpc_cidr
  az_count           = local.env_vars.az_count
  single_nat_gateway = local.env_vars.single_nat_gateway
  enable_flow_logs   = local.env_vars.enable_flow_logs
}
