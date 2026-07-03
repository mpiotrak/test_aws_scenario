# Six tiered security groups. All cross-tier access uses SG-to-SG references
# (no broad CIDRs) except the two unavoidable public ingresses: the public ALB
# (80/443 from the internet) and the WireGuard UDP port.

locals {
  sg_names = {
    alb_public   = "${var.name_prefix}-alb-public"
    web          = "${var.name_prefix}-web"
    alb_internal = "${var.name_prefix}-alb-internal"
    app          = "${var.name_prefix}-app"
    data         = "${var.name_prefix}-data"
    vpn          = "${var.name_prefix}-vpn"
  }
}

resource "aws_security_group" "alb_public" {
  name        = local.sg_names.alb_public
  description = "Public ALB: internet ingress on 80/443"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = local.sg_names.alb_public })
  lifecycle { create_before_destroy = true }
}

resource "aws_security_group" "web" {
  name        = local.sg_names.web
  description = "nginx web tier"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = local.sg_names.web })
  lifecycle { create_before_destroy = true }
}

resource "aws_security_group" "alb_internal" {
  name        = local.sg_names.alb_internal
  description = "Internal ALB in front of the app tier"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = local.sg_names.alb_internal })
  lifecycle { create_before_destroy = true }
}

resource "aws_security_group" "app" {
  name        = local.sg_names.app
  description = "Node.js app tier"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = local.sg_names.app })
  lifecycle { create_before_destroy = true }
}

resource "aws_security_group" "data" {
  name        = local.sg_names.data
  description = "Aurora PostgreSQL data tier"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = local.sg_names.data })
  lifecycle { create_before_destroy = true }
}

resource "aws_security_group" "vpn" {
  name        = local.sg_names.vpn
  description = "WireGuard VPN server"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = local.sg_names.vpn })
  lifecycle { create_before_destroy = true }
}

########################################
# Public ALB
########################################
resource "aws_vpc_security_group_ingress_rule" "alb_public_http" {
  security_group_id = aws_security_group.alb_public.id
  description       = "HTTP from internet (redirected to HTTPS)"
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "alb_public_https" {
  security_group_id = aws_security_group.alb_public.id
  description       = "HTTPS from internet"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "alb_public_to_web" {
  security_group_id            = aws_security_group.alb_public.id
  description                  = "Forward to nginx tier"
  ip_protocol                  = "tcp"
  from_port                    = var.nginx_port
  to_port                      = var.nginx_port
  referenced_security_group_id = aws_security_group.web.id
}

########################################
# Web (nginx) tier
########################################
resource "aws_vpc_security_group_ingress_rule" "web_from_alb" {
  security_group_id            = aws_security_group.web.id
  description                  = "nginx from public ALB"
  ip_protocol                  = "tcp"
  from_port                    = var.nginx_port
  to_port                      = var.nginx_port
  referenced_security_group_id = aws_security_group.alb_public.id
}

# VPN reaches instances on the service port + ICMP only (shell access is via SSM,
# so no broad admin rule is needed).
resource "aws_vpc_security_group_ingress_rule" "web_from_vpn" {
  security_group_id            = aws_security_group.web.id
  description                  = "nginx port from VPN"
  ip_protocol                  = "tcp"
  from_port                    = var.nginx_port
  to_port                      = var.nginx_port
  referenced_security_group_id = aws_security_group.vpn.id
}

resource "aws_vpc_security_group_ingress_rule" "web_icmp_from_vpn" {
  security_group_id            = aws_security_group.web.id
  description                  = "ICMP from VPN"
  ip_protocol                  = "icmp"
  from_port                    = -1
  to_port                      = -1
  referenced_security_group_id = aws_security_group.vpn.id
}

resource "aws_vpc_security_group_egress_rule" "web_to_alb_internal" {
  security_group_id            = aws_security_group.web.id
  description                  = "Proxy to internal ALB"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.alb_internal.id
}

resource "aws_vpc_security_group_egress_rule" "web_https_egress" {
  security_group_id = aws_security_group.web.id
  description       = "HTTPS egress for updates, SSM and Secrets Manager"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

########################################
# Internal ALB
########################################
resource "aws_vpc_security_group_ingress_rule" "alb_internal_from_web" {
  security_group_id            = aws_security_group.alb_internal.id
  description                  = "Internal ALB from nginx"
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.web.id
}

resource "aws_vpc_security_group_egress_rule" "alb_internal_to_app" {
  security_group_id            = aws_security_group.alb_internal.id
  description                  = "Forward to app tier"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.app.id
}

########################################
# App (node) tier
########################################
resource "aws_vpc_security_group_ingress_rule" "app_from_alb_internal" {
  security_group_id            = aws_security_group.app.id
  description                  = "App from internal ALB"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.alb_internal.id
}

resource "aws_vpc_security_group_ingress_rule" "app_from_vpn" {
  security_group_id            = aws_security_group.app.id
  description                  = "app port from VPN"
  ip_protocol                  = "tcp"
  from_port                    = var.app_port
  to_port                      = var.app_port
  referenced_security_group_id = aws_security_group.vpn.id
}

resource "aws_vpc_security_group_ingress_rule" "app_icmp_from_vpn" {
  security_group_id            = aws_security_group.app.id
  description                  = "ICMP from VPN"
  ip_protocol                  = "icmp"
  from_port                    = -1
  to_port                      = -1
  referenced_security_group_id = aws_security_group.vpn.id
}

resource "aws_vpc_security_group_egress_rule" "app_to_data" {
  security_group_id            = aws_security_group.app.id
  description                  = "PostgreSQL to data tier"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.data.id
}

resource "aws_vpc_security_group_egress_rule" "app_https_egress" {
  security_group_id = aws_security_group.app.id
  description       = "HTTPS egress for updates, SSM and Secrets Manager"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}

########################################
# Data (Aurora) tier — ingress only from app + VPN, no egress
########################################
resource "aws_vpc_security_group_ingress_rule" "data_from_app" {
  security_group_id            = aws_security_group.data.id
  description                  = "PostgreSQL from app tier"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.app.id
}

resource "aws_vpc_security_group_ingress_rule" "data_from_vpn" {
  security_group_id            = aws_security_group.data.id
  description                  = "PostgreSQL from VPN (admin)"
  ip_protocol                  = "tcp"
  from_port                    = var.db_port
  to_port                      = var.db_port
  referenced_security_group_id = aws_security_group.vpn.id
}

########################################
# VPN (WireGuard) server
########################################
resource "aws_vpc_security_group_ingress_rule" "vpn_wireguard" {
  for_each          = toset(var.vpn_allowed_cidrs)
  security_group_id = aws_security_group.vpn.id
  description       = "WireGuard UDP"
  ip_protocol       = "udp"
  from_port         = var.wireguard_port
  to_port           = var.wireguard_port
  cidr_ipv4         = each.value
}

resource "aws_vpc_security_group_egress_rule" "vpn_to_vpc" {
  security_group_id = aws_security_group.vpn.id
  description       = "Route VPN client traffic into the VPC"
  ip_protocol       = "-1"
  cidr_ipv4         = var.vpc_cidr
}

resource "aws_vpc_security_group_egress_rule" "vpn_https_egress" {
  security_group_id = aws_security_group.vpn.id
  description       = "HTTPS egress for updates, SSM and SSM Parameter Store"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  cidr_ipv4         = "0.0.0.0/0"
}
