variable "name_prefix" {
  type        = string
  description = "Name prefix for the cluster and related resources."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Data-tier subnets (spanning 3 AZs) for the DB subnet group."
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security groups attached to the cluster (data tier)."
}

variable "database_name" {
  type        = string
  default     = "appdb"
  description = "Initial database name."
}

variable "master_username" {
  type        = string
  default     = "dbadmin"
  description = "Master username (password managed by Secrets Manager)."
}

variable "engine_version" {
  type        = string
  default     = "16.4"
  description = "Aurora PostgreSQL engine version."
}

variable "parameter_group_family" {
  type        = string
  default     = "aurora-postgresql16"
  description = "Cluster parameter group family (must match engine_version major)."
}

variable "min_capacity" {
  type        = number
  default     = 0.5
  description = "Serverless v2 minimum ACUs. 0 = scale to zero / auto-pause when idle (cheapest; adds cold-start latency). 0.5 keeps it always-warm."
}

variable "max_capacity" {
  type        = number
  default     = 1
  description = "Serverless v2 maximum ACUs."
}

variable "add_reader" {
  type        = bool
  default     = false
  description = "Add a second instance in another AZ for HA (costs more)."
}

variable "backup_retention_days" {
  type        = number
  default     = 7
  description = "Automated backup retention in days."
}

variable "deletion_protection" {
  type        = bool
  default     = false
  description = "Protect the cluster from deletion (enable in prod)."
}

variable "skip_final_snapshot" {
  type        = bool
  default     = true
  description = "Skip the final snapshot on destroy (true for a lab)."
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Additional tags."
}
