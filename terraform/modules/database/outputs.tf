output "address" {
  value = aws_db_instance.this.address
}

output "port" {
  value = aws_db_instance.this.port
}

output "database_name" {
  value = aws_db_instance.this.db_name
}

output "db_secret_name" {
  value = aws_secretsmanager_secret.db.name
}

output "jwt_secret_name" {
  value = aws_secretsmanager_secret.jwt.name
}

output "identifier" {
  value = aws_db_instance.this.identifier
}
