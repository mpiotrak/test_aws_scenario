variable "name_prefix" {
  type        = string
  description = "Name prefix for the ALB and its target group."
}

variable "vpc_id" {
  type        = string
  description = "VPC the target group lives in."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subnets to place the ALB in (public for internet-facing, app for internal)."
}

variable "security_group_id" {
  type        = string
  description = "Security group attached to the ALB."
}

variable "internal" {
  type        = bool
  default     = false
  description = "Whether the ALB is internal (private) or internet-facing."
}

variable "target_port" {
  type        = number
  description = "Port the backends listen on."
}

variable "health_check_path" {
  type        = string
  default     = "/healthz"
  description = "HTTP path used for target health checks."
}

variable "enable_https" {
  type        = bool
  default     = false
  description = "Terminate HTTPS (443) and redirect HTTP->HTTPS. Requires certificate_arn."
}

variable "certificate_arn" {
  type        = string
  default     = null
  description = "ACM certificate ARN for the HTTPS listener (required when enable_https)."
}

variable "ssl_policy" {
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  description = "TLS policy for the HTTPS listener."
}

variable "access_logs_bucket" {
  type        = string
  default     = null
  description = "S3 bucket for ALB access logs (logging disabled when null)."
}

variable "drop_invalid_header_fields" {
  type        = bool
  default     = true
  description = "Drop HTTP headers with invalid fields (security best practice)."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags."
}
