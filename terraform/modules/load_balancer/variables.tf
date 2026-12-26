variable "project_name" {
  description = "Name used in resource names"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "deletion_protection" {
  description = "Block deletion of the load balancer"
  type        = bool
}

variable "certificate_arn" {
  description = "ACM certificate. When set, HTTPS is served and HTTP redirects to it."
  type        = string
  default     = null
}
