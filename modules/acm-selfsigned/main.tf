# Lab-only TLS: self-signed cert imported into ACM so the ALB can serve HTTPS
# without a domain. Browsers warn. For real domains, pass a DNS-validated ARN instead.

resource "tls_private_key" "this" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "this" {
  private_key_pem = tls_private_key.this.private_key_pem

  subject {
    common_name  = var.common_name
    organization = var.name_prefix
  }

  validity_period_hours = var.validity_hours

  allowed_uses = [
    "key_encipherment",
    "digital_signature",
    "server_auth",
  ]
}

resource "aws_acm_certificate" "this" {
  private_key      = tls_private_key.this.private_key_pem
  certificate_body = tls_self_signed_cert.this.cert_pem
  tags             = merge(var.tags, { Name = "${var.name_prefix}-selfsigned" })

  lifecycle { create_before_destroy = true }
}
