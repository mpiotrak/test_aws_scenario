variable "name_prefix" {
  type        = string
  description = "Prefix applied to all resource names/tags (e.g. test-aws-scenario-dev)."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC (a /16 is assumed for the /24 subnet layout)."
}

variable "az_count" {
  type        = number
  default     = 3
  description = "Number of Availability Zones to spread subnets across."

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3 for this lab layout."
  }
}

variable "single_nat_gateway" {
  type        = bool
  default     = true
  description = "Use one shared NAT gateway (cheap) instead of one per AZ (HA)."
}

variable "enable_flow_logs" {
  type        = bool
  default     = true
  description = "Emit VPC Flow Logs to CloudWatch Logs."
}

variable "flow_logs_retention_days" {
  type        = number
  default     = 14
  description = "Retention for the VPC Flow Logs log group."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags merged onto all resources."
}
