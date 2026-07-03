# Shared definition for the WireGuard VPN server.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/vpn"
}

dependency "network" {
  config_path                             = "${get_terragrunt_dir()}/../network"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    public_subnet_ids = ["subnet-00000000000000001", "subnet-00000000000000002", "subnet-00000000000000003"]
  }
}

dependency "security_groups" {
  config_path                             = "${get_terragrunt_dir()}/../security-groups"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    vpn_sg_id = "sg-00000000000000006"
  }
}

inputs = {
  ami_id             = local.env_vars.vpn_ami_id
  subnet_id          = dependency.network.outputs.public_subnet_ids[0]
  security_group_ids = [dependency.security_groups.outputs.vpn_sg_id]
  region             = local.env_vars.aws_region
}
