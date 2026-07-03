variable "name_prefix" {
  type        = string
  description = "Name prefix for tags."
}

variable "common_name" {
  type        = string
  default     = "lab.example.internal"
  description = "Common name / subject for the self-signed certificate."
}

variable "validity_hours" {
  type        = number
  default     = 8760 # 1 year
  description = "Certificate validity in hours."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags."
}
