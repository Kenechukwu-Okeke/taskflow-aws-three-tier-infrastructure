variable "aws_region" {
  description = "Region for the state bucket"
  type        = string
  default     = "us-east-1"
}

# GitHub repository allowed to deploy. IDs: https://api.github.com/repos/<owner>/<repo>
variable "github_owner" {
  type    = string
  default = "Kenechukwu-Okeke"
}

variable "github_owner_id" {
  type    = number
  default = 146447026
}

variable "github_repo" {
  type    = string
  default = "taskflow-aws-three-tier-infrastructure"
}

variable "github_repo_id" {
  type    = number
  default = 1512448817
}

# Subdomain delegated to Route 53. The parent domain stays at the registrar.
variable "app_domain" {
  type    = string
  default = "taskflow.kenedevops.online"
}
