variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name used in resource names and tags"
  type        = string
  default     = "taskflow"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "app_ami_id" {
  description = "Application image built by Packer"
  type        = string
  default     = "ami-0cc44ea6dc7c33bf0"
}

# Set in secret.auto.tfvars, which git ignores.
variable "alarm_email" {
  description = "Address that receives alarms"
  type        = string
  sensitive   = true # keeps it out of plan output in CI logs
}

variable "app_domain" {
  description = "Domain whose zone and certificate bootstrap created"
  type        = string
  default     = "taskflow.kenedevops.online"
}
