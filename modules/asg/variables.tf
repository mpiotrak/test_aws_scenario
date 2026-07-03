variable "name_prefix" {
  type        = string
  description = "Name prefix for the launch template, ASG and IAM role."
}

variable "ami_id" {
  type        = string
  description = "AMI ID to launch (golden AMI baked by Packer)."
}

variable "instance_type" {
  type        = string
  default     = "t4g.micro"
  description = "EC2 instance type (Graviton/arm64, smallest usable)."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Private subnets to launch instances into."
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security groups attached to the instances."
}

variable "target_group_arns" {
  type        = list(string)
  default     = []
  description = "ALB target group ARNs to register instances with."
}

variable "min_size" {
  type        = number
  default     = 2
  description = "Minimum ASG size."
}

variable "max_size" {
  type        = number
  default     = 5
  description = "Maximum ASG size."
}

variable "desired_capacity" {
  type        = number
  default     = 2
  description = "Desired ASG size."
}

variable "user_data" {
  type        = string
  default     = ""
  description = "Plain-text user_data (cloud-init); base64-encoded by the module."
}

variable "root_volume_size" {
  type        = number
  default     = 8
  description = "Root EBS volume size in GiB."
}

variable "secret_arns" {
  type        = list(string)
  default     = []
  description = "Secrets Manager secret ARNs the instances may read (least privilege)."
}

variable "additional_policy_arns" {
  type        = list(string)
  default     = []
  description = "Extra managed policy ARNs to attach to the instance role."
}

variable "cpu_target" {
  type        = number
  default     = 60
  description = "Target-tracking average CPU utilization (%)."
}

variable "detailed_monitoring" {
  type        = bool
  default     = false
  description = "Enable 1-minute detailed CloudWatch metrics (extra cost). Basic (5-min) is free."
}

variable "health_check_grace_period" {
  type        = number
  default     = 300
  description = "Seconds to wait before ASG health checks after launch."
}

variable "use_elb_health_check" {
  type        = bool
  default     = true
  description = "Use ELB health checks (vs EC2 only)."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags (also propagated to instances)."
}
