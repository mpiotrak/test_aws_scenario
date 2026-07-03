# Shared definition for the nginx web-tier Auto Scaling Group.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/asg"
}

dependency "network" {
  config_path                             = "${get_terragrunt_dir()}/../network"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    web_subnet_ids = ["subnet-00000000000000007", "subnet-00000000000000008", "subnet-00000000000000009"]
  }
}

dependency "security_groups" {
  config_path                             = "${get_terragrunt_dir()}/../security-groups"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    web_sg_id = "sg-00000000000000003"
  }
}

dependency "alb_public" {
  config_path                             = "${get_terragrunt_dir()}/../alb-public"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    target_group_arn = "arn:aws:elasticloadbalancing:eu-central-1:000000000000:targetgroup/mock/0000000000000000"
  }
}

dependency "alb_internal" {
  config_path                             = "${get_terragrunt_dir()}/../alb-internal"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    dns_name = "internal-mock.eu-central-1.elb.amazonaws.com"
  }
}

inputs = {
  ami_id             = local.env_vars.nginx_ami_id
  instance_type      = local.env_vars.instance_type
  subnet_ids         = dependency.network.outputs.web_subnet_ids
  security_group_ids = [dependency.security_groups.outputs.web_sg_id]
  target_group_arns  = [dependency.alb_public.outputs.target_group_arn]

  min_size            = local.env_vars.web_min_size
  max_size            = local.env_vars.web_max_size
  desired_capacity    = local.env_vars.web_desired_capacity
  detailed_monitoring = local.env_vars.detailed_monitoring

  user_data = templatefile("${get_repo_root()}/infrastructure/_envcommon/templates/web_user_data.sh.tpl", {
    internal_alb_dns = dependency.alb_internal.outputs.dns_name
  })
}
