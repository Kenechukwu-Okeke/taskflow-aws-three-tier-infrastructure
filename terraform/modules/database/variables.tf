variable "project_name" {
  description = "Name used in resource names"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "subnet_ids" {
  description = "Private database subnets"
  type        = list(string)
}

variable "security_group_id" {
  description = "Database security group"
  type        = string
}

variable "instance_class" {
  description = "RDS instance size"
  type        = string
}

variable "multi_az" {
  description = "Standby in a second Availability Zone"
  type        = bool
}

variable "backup_retention_days" {
  description = "Days automated backups are kept"
  type        = number
}

variable "deletion_protection" {
  description = "Block deletion of the database"
  type        = bool
}

variable "skip_final_snapshot" {
  description = "Delete without a final snapshot"
  type        = bool
}

variable "secret_recovery_days" {
  description = "Days a deleted secret can be recovered, 0 deletes immediately"
  type        = number
}

variable "engine_version" {
  description = "PostgreSQL major version"
  type        = string
  default     = "16"
}
