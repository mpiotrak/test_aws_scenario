# Per-environment values for dev. This is the ONLY place env-specific values live;
# everything else is shared via infrastructure/_envcommon and infrastructure/terragrunt.hcl (DRY).
locals {
  env        = "dev"
  aws_region = "eu-central-1"

  # Remote state. Bucket names are global — append your own unique suffix.
  state_bucket = "test-aws-scenario-tfstate-dev-CHANGEME"

  # Networking
  vpc_cidr           = "10.10.0.0/16"
  az_count           = 3
  single_nat_gateway = true # dev: one NAT to save cost
  enable_flow_logs   = true
  vpn_allowed_cidrs  = ["0.0.0.0/0"] # dev only — narrow to known IPs for real use

  # Compute (smallest usable; ASG bounds per the brief)
  instance_type        = "t4g.micro"
  detailed_monitoring  = false # basic (5-min) metrics are free
  web_min_size         = 2
  web_max_size         = 5
  web_desired_capacity = 2
  app_min_size         = 2
  app_max_size         = 5
  app_desired_capacity = 2

  # Golden AMIs — replace with the IDs printed by `packer build` (see runbook).
  # The placeholders let `plan`/`validate` run offline with mocked dependencies.
  nginx_ami_id = "ami-00000000000000000"
  node_ami_id  = "ami-00000000000000000"
  vpn_ami_id   = "ami-00000000000000000"

  # Data tier
  aurora_min_capacity        = 0 # scale to zero (auto-pause) when idle — cheapest
  aurora_max_capacity        = 1
  aurora_add_reader          = false
  aurora_deletion_protection = false
  aurora_skip_final_snapshot = true

  # TLS: self-signed lab cert unless a real ACM ARN is provided.
  enable_https        = true
  acm_certificate_arn = null
}
