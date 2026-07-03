# Shared definition for the lab self-signed ACM certificate. Only used when an
# environment enables HTTPS without providing a real ACM certificate ARN.
locals {
  env_vars = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules/acm-selfsigned"
}

inputs = {
  common_name = "${local.env_vars.env}.lab.example.internal"
}
