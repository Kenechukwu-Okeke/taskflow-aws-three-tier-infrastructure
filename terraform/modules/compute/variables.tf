variable "project_name" {
  description = "Name used in resource names"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "ami_id" {
  description = "Image built by Packer"
  type        = string
}

variable "instance_type" {
  description = "Instance size"
  type        = string
}

variable "subnet_ids" {
  description = "Private application subnets"
  type        = list(string)
}

variable "security_group_id" {
  description = "Application security group"
  type        = string
}

variable "instance_profile_name" {
  description = "Application instance profile"
  type        = string
}

variable "target_group_arn" {
  description = "Load balancer target group"
  type        = string
}

variable "min_size" {
  description = "Fewest instances"
  type        = number
}

variable "max_size" {
  description = "Most instances"
  type        = number
}

variable "detailed_monitoring" {
  description = "One-minute EC2 metrics"
  type        = bool
}

variable "db_host" {
  description = "Database host name"
  type        = string
}

variable "db_port" {
  description = "Database port"
  type        = number
}

variable "db_name" {
  description = "Database name"
  type        = string
}

variable "db_secret_name" {
  description = "Secret with the database credentials"
  type        = string
}

variable "jwt_secret_name" {
  description = "Secret with the token signing key"
  type        = string
}

variable "cpu_target_percent" {
  description = "Average CPU the Auto Scaling Group tries to hold"
  type        = number
  default     = 50
}

variable "log_prefix" {
  description = "CloudWatch log group prefix"
  type        = string
}

# Passed in: a data source would be re-read whenever a dependency changes,
# and show the launch template as changed.
variable "aws_region" {
  description = "AWS region"
  type        = string
}
