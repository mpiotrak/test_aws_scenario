variable "name_prefix" {
  type        = string
  description = "Name prefix for the VPN instance and IAM role."
}

variable "ami_id" {
  type        = string
  description = "WireGuard golden AMI ID."
}

variable "instance_type" {
  type        = string
  default     = "t4g.nano"
  description = "VPN instance type (smallest usable)."
}

variable "subnet_id" {
  type        = string
  description = "Public subnet to place the VPN server in."
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security groups attached to the VPN instance (the vpn SG)."
}

variable "region" {
  type        = string
  description = "AWS region (used in user_data to publish the server public key to SSM)."
}

variable "pubkey_param_name" {
  type        = string
  default     = null
  description = "SSM parameter name to publish the server public key to. Defaults to /<name_prefix>/wireguard/server_public_key."
}

variable "root_volume_size" {
  type        = number
  default     = 8
  description = "Root EBS volume size in GiB."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags."
}
