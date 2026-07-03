variable "name_prefix" {
  type        = string
  description = "Prefix applied to all security group names/tags."
}

variable "vpc_id" {
  type        = string
  description = "VPC the security groups belong to."
}

variable "vpc_cidr" {
  type        = string
  description = "VPC CIDR (used for VPN egress into the VPC)."
}

variable "vpn_allowed_cidrs" {
  type        = list(string)
  default     = ["0.0.0.0/0"]
  description = "Source CIDRs permitted to reach the WireGuard UDP port. Narrow this to known office/home IPs in real use."
}

variable "wireguard_port" {
  type        = number
  default     = 51820
  description = "WireGuard UDP listen port."
}

variable "nginx_port" {
  type        = number
  default     = 80
  description = "Port nginx listens on (public ALB target)."
}

variable "app_port" {
  type        = number
  default     = 3000
  description = "Port the Node.js app listens on (internal ALB target)."
}

variable "db_port" {
  type        = number
  default     = 5432
  description = "PostgreSQL port."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags merged onto all security groups."
}
