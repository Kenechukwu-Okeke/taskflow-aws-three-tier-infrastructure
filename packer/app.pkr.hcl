# Builds the application image: Amazon Linux 2023 configured by Ansible.
# The build instance is private and reached through Session Manager.
packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "~> 1.3"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = "~> 1.1"
    }
  }
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "environment" {
  description = "Environment whose network and build role are used"
  type        = string
  default     = "dev"
}

variable "app_ref" {
  description = "Commit, tag or branch of the application to build"
  type        = string
  default     = "HEAD"
}

variable "app_source_dir" {
  description = "Checkout of the taskflow repository"
  type        = string
  default     = "../../taskflow"
}

locals {
  name      = "taskflow-${var.environment}"
  timestamp = formatdate("YYYYMMDD-hhmmss", timestamp())
}

source "amazon-ebs" "app" {
  region        = var.region
  instance_type = "t3.small"
  ami_name      = "taskflow-app-${local.timestamp}"

  source_ami_filter {
    filters = {
      name                = "al2023-ami-2023.*-x86_64"
      virtualization-type = "hvm"
      root-device-type    = "ebs"
    }
    owners      = ["amazon"]
    most_recent = true
  }

  subnet_filter {
    filters = {
      "tag:Name" = "${local.name}-app-${var.region}a"
    }
  }

  security_group_filter {
    filters = {
      "tag:Name" = "${local.name}-packer"
    }
  }

  associate_public_ip_address = false
  iam_instance_profile        = "${local.name}-packer"
  communicator                = "ssh"
  ssh_username                = "ec2-user"
  ssh_interface               = "session_manager"

  metadata_options {
    http_tokens                 = "required"
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 1
  }
  imds_support = "v2.0"

  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = 10
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name      = "taskflow-app"
    Project   = "taskflow"
    ManagedBy = "packer"
  }
  run_tags = {
    Name = "taskflow-packer-build"
  }
}

build {
  sources = ["source.amazon-ebs.app"]

  # The second run checks idempotency: it must report changed=0.
  provisioner "ansible" {
    playbook_file = "../ansible/playbooks/configure-app.yml"
    user          = "ec2-user"
    use_proxy     = false
    ansible_env_vars = [
      "ANSIBLE_CONFIG=../ansible/ansible.cfg",
      "ANSIBLE_HOST_KEY_CHECKING=False",
    ]
    extra_arguments = ["-e", "app_ref=${var.app_ref}", "-e", "app_source_dir=${abspath(var.app_source_dir)}"]
  }

  provisioner "ansible" {
    playbook_file = "../ansible/playbooks/configure-app.yml"
    user          = "ec2-user"
    use_proxy     = false
    ansible_env_vars = [
      "ANSIBLE_CONFIG=../ansible/ansible.cfg",
      "ANSIBLE_HOST_KEY_CHECKING=False",
    ]
    extra_arguments = ["-e", "app_ref=${var.app_ref}", "-e", "app_source_dir=${abspath(var.app_source_dir)}"]
  }

  post-processor "manifest" {
    output = "packer-manifest.json"
  }
}
