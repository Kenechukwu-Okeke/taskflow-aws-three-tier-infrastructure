# DNS zone and certificate for the app. They live here so that destroying an
# environment does not delete them: recreating the zone would change its name
# servers, which are entered by hand at the registrar (Namecheap).
resource "aws_route53_zone" "app" {
  name = var.app_domain

  lifecycle {
    prevent_destroy = true
  }
}

# Covers prod (the domain itself) and dev (a name under it).
resource "aws_acm_certificate" "app" {
  domain_name               = var.app_domain
  subject_alternative_names = ["*.${var.app_domain}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# ACM keeps renewing the certificate while these records exist.
resource "aws_route53_record" "certificate_validation" {
  for_each = {
    for o in aws_acm_certificate.app.domain_validation_options : o.domain_name => o
  }

  zone_id         = aws_route53_zone.app.zone_id
  name            = each.value.resource_record_name
  type            = each.value.resource_record_type
  records         = [each.value.resource_record_value]
  ttl             = 300
  allow_overwrite = true # both names share one record
}

output "app_domain_name_servers" {
  description = "Enter these as NS records at the registrar"
  value       = aws_route53_zone.app.name_servers
}
