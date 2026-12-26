# Private PostgreSQL database and the application's secrets.
# Passwords are generated as ephemeral values and passed through write-only
# arguments, so they are never stored in Terraform state or plan files.
locals {
  name     = "${var.project_name}-${var.environment}"
  prefix   = "${var.project_name}/${var.environment}"
  username = "taskflow_admin"
}

ephemeral "random_password" "db" {
  length  = 32
  special = false # keeps the value safe inside a connection URL
}

ephemeral "random_password" "jwt" {
  length  = 64
  special = false
}

resource "aws_secretsmanager_secret" "db" {
  name                    = "${local.prefix}/database"
  recovery_window_in_days = var.secret_recovery_days
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string_wo = jsonencode({
    username = local.username
    password = ephemeral.random_password.db.result
  })
  secret_string_wo_version = 1
}

# Read the stored password back, so the database always matches the secret.
ephemeral "aws_secretsmanager_secret_version" "db" {
  secret_id  = aws_secretsmanager_secret.db.id
  version_id = aws_secretsmanager_secret_version.db.version_id
}

resource "aws_secretsmanager_secret" "jwt" {
  name                    = "${local.prefix}/jwt"
  recovery_window_in_days = var.secret_recovery_days
}

resource "aws_secretsmanager_secret_version" "jwt" {
  secret_id                = aws_secretsmanager_secret.jwt.id
  secret_string_wo         = ephemeral.random_password.jwt.result
  secret_string_wo_version = 1
}

resource "aws_db_subnet_group" "this" {
  name       = local.name
  subnet_ids = var.subnet_ids
}

resource "aws_db_instance" "this" {
  identifier     = local.name
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name             = "taskflow"
  username            = local.username
  password_wo         = jsondecode(ephemeral.aws_secretsmanager_secret_version.db.secret_string).password
  password_wo_version = 1

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period   = var.backup_retention_days
  copy_tags_to_snapshot     = true
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : "${local.name}-final"

  auto_minor_version_upgrade = true

  enabled_cloudwatch_logs_exports = ["postgresql"]
}
