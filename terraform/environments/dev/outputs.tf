output "vpc_id" {
  value = module.networking.vpc_id
}

output "public_subnet_ids" {
  value = module.networking.public_subnet_ids
}

output "app_subnet_ids" {
  value = module.networking.app_subnet_ids
}

output "db_subnet_ids" {
  value = module.networking.db_subnet_ids
}

output "alb_security_group_id" {
  value = module.security.alb_security_group_id
}

output "app_security_group_id" {
  value = module.security.app_security_group_id
}

output "db_security_group_id" {
  value = module.security.db_security_group_id
}

output "app_instance_profile_name" {
  value = module.iam.app_instance_profile_name
}

output "app_role_arn" {
  value = module.iam.app_role_arn
}

output "packer_instance_profile_name" {
  value = module.iam.packer_instance_profile_name
}

output "database_address" {
  value = module.database.address
}

output "database_port" {
  value = module.database.port
}

output "database_name" {
  value = module.database.database_name
}

output "db_secret_name" {
  value = module.database.db_secret_name
}

output "jwt_secret_name" {
  value = module.database.jwt_secret_name
}

output "app_url" {
  value = "http://${module.load_balancer.dns_name}"
}

output "autoscaling_group_name" {
  value = module.compute.autoscaling_group_name
}
