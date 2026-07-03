variable "region" {
  type        = string
  default     = "eu-central-1"
  description = "AWS region to build the AMI in (Frankfurt)."
}

variable "instance_type" {
  type        = string
  default     = "t4g.micro"
  description = "Build instance type (Graviton/arm64, smallest usable)."
}

variable "ssh_username" {
  type        = string
  default     = "ec2-user"
  description = "SSH user of the source AL2023 AMI."
}

variable "project" {
  type        = string
  default     = "test-aws-scenario"
  description = "Project prefix for AMI names/tags."
}

locals {
  timestamp = formatdate("YYYYMMDD-hhmmss", timestamp())
  common_tags = {
    Project   = var.project
    ManagedBy = "packer"
    OS        = "al2023"
    Arch      = "arm64"
  }
}

# Latest Amazon Linux 2023 arm64 AMI (owner: Amazon).
data "amazon-ami" "al2023_arm64" {
  filters = {
    name                = "al2023-ami-2023.*-arm64"
    virtualization-type = "hvm"
    root-device-type    = "ebs"
  }
  owners      = ["137112412989"]
  most_recent = true
  region      = var.region
}
