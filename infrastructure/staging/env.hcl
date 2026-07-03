# Per-environment values for staging (production-like, still cost-conscious).
locals {
  env        = "staging"
  aws_region = "eu-central-1"

  state_bucket = "test-aws-scenario-tfstate-staging-CHANGEME"

  vpc_cidr           = "10.20.0.0/16"
  az_count           = 3
  single_nat_gateway = true
  enable_flow_logs   = true
  vpn_allowed_cidrs  = ["0.0.0.0/0"] # narrow before real use

  instance_type        = "t4g.micro"
  detailed_monitoring  = false
  web_min_size         = 2
  web_max_size         = 5
  web_desired_capacity = 2
  app_min_size         = 2
  app_max_size         = 5
  app_desired_capacity = 2

  nginx_ami_id = "ami-00000000000000000"
  node_ami_id  = "ami-00000000000000000"
  vpn_ami_id   = "ami-00000000000000000"

  aurora_min_capacity        = 0 # scale to zero when idle
  aurora_max_capacity        = 2
  aurora_add_reader          = false
  aurora_deletion_protection = false
  aurora_skip_final_snapshot = true

  enable_https        = true
  acm_certificate_arn = null
}
