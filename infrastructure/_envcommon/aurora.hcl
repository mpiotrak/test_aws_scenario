# Shared definition for the Aurora PostgreSQL data tier.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/aurora"
}

dependency "network" {
  config_path                             = "${get_terragrunt_dir()}/../network"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    data_subnet_ids = ["subnet-0000000000000000d", "subnet-0000000000000000e", "subnet-0000000000000000f"]
  }
}

dependency "security_groups" {
  config_path                             = "${get_terragrunt_dir()}/../security-groups"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    data_sg_id = "sg-00000000000000005"
  }
}

inputs = {
  subnet_ids          = dependency.network.outputs.data_subnet_ids
  security_group_ids  = [dependency.security_groups.outputs.data_sg_id]
  min_capacity        = local.env_vars.aurora_min_capacity
  max_capacity        = local.env_vars.aurora_max_capacity
  add_reader          = local.env_vars.aurora_add_reader
  deletion_protection = local.env_vars.aurora_deletion_protection
  skip_final_snapshot = local.env_vars.aurora_skip_final_snapshot
}
