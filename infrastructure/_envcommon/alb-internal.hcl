# Shared definition for the internal ALB in front of the Node.js app tier.
terraform {
  source = "${get_repo_root()}/modules/alb"
}

dependency "network" {
  config_path                             = "${get_terragrunt_dir()}/../network"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    vpc_id         = "vpc-00000000000000000"
    app_subnet_ids = ["subnet-00000000000000004", "subnet-00000000000000005", "subnet-00000000000000006"]
  }
}

dependency "security_groups" {
  config_path                             = "${get_terragrunt_dir()}/../security-groups"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    alb_internal_sg_id = "sg-00000000000000002"
  }
}

inputs = {
  vpc_id            = dependency.network.outputs.vpc_id
  subnet_ids        = dependency.network.outputs.app_subnet_ids
  security_group_id = dependency.security_groups.outputs.alb_internal_sg_id
  internal          = true
  target_port       = 3000
  health_check_path = "/healthz"
  enable_https      = false
}
