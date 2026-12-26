module "networking" {
  source = "../../modules/networking"

  project_name       = var.project_name
  environment        = var.environment
  availability_zones = ["${var.aws_region}a", "${var.aws_region}b"]
  single_nat_gateway = false # one NAT Gateway per zone
}

module "security" {
  source = "../../modules/security"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.networking.vpc_id

  alb_ingress_ports = ["80", "443"]
}

module "iam" {
  source = "../../modules/iam"

  project_name = var.project_name
  environment  = var.environment
}

# Production settings: standby database, protected data.
module "database" {
  source = "../../modules/database"

  project_name      = var.project_name
  environment       = var.environment
  subnet_ids        = module.networking.db_subnet_ids
  security_group_id = module.security.db_security_group_id

  instance_class        = "db.t4g.micro"
  multi_az              = true
  backup_retention_days = 7
  deletion_protection   = true
  skip_final_snapshot   = false
  secret_recovery_days  = 30
}

module "load_balancer" {
  source = "../../modules/load_balancer"

  project_name        = var.project_name
  environment         = var.environment
  vpc_id              = module.networking.vpc_id
  public_subnet_ids   = module.networking.public_subnet_ids
  security_group_id   = module.security.alb_security_group_id
  deletion_protection = true
  certificate_arn     = data.aws_acm_certificate.app.arn
}

# The zone and certificate are created in terraform/bootstrap.
data "aws_route53_zone" "app" {
  name = var.app_domain
}

data "aws_acm_certificate" "app" {
  domain      = var.app_domain
  statuses    = ["ISSUED"]
  most_recent = true
}

resource "aws_route53_record" "app" {
  zone_id = data.aws_route53_zone.app.zone_id
  name    = var.app_domain
  type    = "A"

  alias {
    name                   = module.load_balancer.dns_name
    zone_id                = module.load_balancer.zone_id
    evaluate_target_health = true
  }
}

module "compute" {
  source = "../../modules/compute"

  project_name          = var.project_name
  environment           = var.environment
  aws_region            = var.aws_region
  ami_id                = var.app_ami_id
  instance_type         = "t3.micro"
  subnet_ids            = module.networking.app_subnet_ids
  security_group_id     = module.security.app_security_group_id
  instance_profile_name = module.iam.app_instance_profile_name
  target_group_arn      = module.load_balancer.target_group_arn
  min_size              = 2
  max_size              = 4
  detailed_monitoring   = true
  log_prefix            = "/${var.project_name}/${var.environment}"

  db_host         = module.database.address
  db_port         = module.database.port
  db_name         = module.database.database_name
  db_secret_name  = module.database.db_secret_name
  jwt_secret_name = module.database.jwt_secret_name

  # Instances need outbound routes, permissions and the secrets when they boot.
  depends_on = [module.networking, module.iam, module.database]
}

module "monitoring" {
  source = "../../modules/monitoring"

  project_name            = var.project_name
  environment             = var.environment
  alarm_email             = var.alarm_email
  log_retention_days      = 30
  autoscaling_group_name  = module.compute.autoscaling_group_name
  max_instances           = 4
  alb_arn_suffix          = module.load_balancer.arn_suffix
  target_group_arn_suffix = module.load_balancer.target_group_arn_suffix
  db_identifier           = module.database.identifier
}
