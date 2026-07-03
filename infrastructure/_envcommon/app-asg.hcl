# Shared definition for the Node.js app-tier Auto Scaling Group.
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
    app_subnet_ids = ["subnet-0000000000000000a", "subnet-0000000000000000b", "subnet-0000000000000000c"]
  }
}

dependency "security_groups" {
  config_path                             = "${get_terragrunt_dir()}/../security-groups"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    app_sg_id = "sg-00000000000000004"
  }
}

dependency "alb_internal" {
  config_path                             = "${get_terragrunt_dir()}/../alb-internal"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    target_group_arn = "arn:aws:elasticloadbalancing:eu-central-1:000000000000:targetgroup/mockapp/0000000000000000"
  }
}

dependency "aurora" {
  config_path                             = "${get_terragrunt_dir()}/../aurora"
  mock_outputs_allowed_terraform_commands = ["validate", "plan", "init", "destroy", "output"]
  mock_outputs = {
    cluster_endpoint       = "mock-aurora.cluster-xxxx.eu-central-1.rds.amazonaws.com"
    database_name          = "appdb"
    master_user_secret_arn = "arn:aws:secretsmanager:eu-central-1:000000000000:secret:mock-000000"
  }
}

inputs = {
  ami_id             = local.env_vars.node_ami_id
  instance_type      = local.env_vars.instance_type
  subnet_ids         = dependency.network.outputs.app_subnet_ids
  security_group_ids = [dependency.security_groups.outputs.app_sg_id]
  target_group_arns  = [dependency.alb_internal.outputs.target_group_arn]
  secret_arns        = [dependency.aurora.outputs.master_user_secret_arn]

  min_size            = local.env_vars.app_min_size
  max_size            = local.env_vars.app_max_size
  desired_capacity    = local.env_vars.app_desired_capacity
  detailed_monitoring = local.env_vars.detailed_monitoring

  user_data = templatefile("${get_repo_root()}/infrastructure/_envcommon/templates/app_user_data.sh.tpl", {
    region        = local.env_vars.aws_region
    db_secret_arn = dependency.aurora.outputs.master_user_secret_arn
    db_host       = dependency.aurora.outputs.cluster_endpoint
    db_name       = dependency.aurora.outputs.database_name
  })
}
