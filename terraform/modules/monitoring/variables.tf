variable "project_name" {
  description = "Name used in resource names"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "alarm_email" {
  description = "Address that receives alarms"
  type        = string
}

variable "log_retention_days" {
  description = "Days logs are kept"
  type        = number
}

variable "autoscaling_group_name" {
  description = "Application Auto Scaling Group"
  type        = string
}

variable "max_instances" {
  description = "Most instances the group may run"
  type        = number
}

variable "alb_arn_suffix" {
  description = "Load balancer ARN suffix"
  type        = string
}

variable "target_group_arn_suffix" {
  description = "Target group ARN suffix"
  type        = string
}

variable "db_identifier" {
  description = "RDS instance identifier"
  type        = string
}

