# Per-environment values for prod (HA + protective settings).
locals {
  env        = "prod"
  aws_region = "eu-central-1"

  state_bucket = "test-aws-scenario-tfstate-prod-CHANGEME"

  vpc_cidr           = "10.30.0.0/16"
  az_count           = 3
  single_nat_gateway = false # prod: one NAT per AZ for resilience
  enable_flow_logs   = true
  vpn_allowed_cidrs  = ["203.0.113.0/24"] # example office range — set your real admin CIDRs

  instance_type        = "t4g.small"
  detailed_monitoring  = true # 1-min metrics for prod observability
  web_min_size         = 2
  web_max_size         = 5
  web_desired_capacity = 2
  app_min_size         = 2
  app_max_size         = 5
  app_desired_capacity = 2

  nginx_ami_id = "ami-00000000000000000"
  node_ami_id  = "ami-00000000000000000"
  vpn_ami_id   = "ami-00000000000000000"

  aurora_min_capacity        = 0.5
  aurora_max_capacity        = 4
  aurora_add_reader          = true # HA: reader in a second AZ
  aurora_deletion_protection = true
  aurora_skip_final_snapshot = false

  enable_https = true
  # In prod, supply a real DNS-validated ACM certificate ARN here.
  acm_certificate_arn = null
}
