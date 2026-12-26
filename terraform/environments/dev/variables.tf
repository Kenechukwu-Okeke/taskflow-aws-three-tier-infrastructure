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
  default     = "dev"
}

variable "app_ami_id" {
  description = "Application image built by Packer"
  type        = string
  default     = "ami-008b040fead127a1b"
}
