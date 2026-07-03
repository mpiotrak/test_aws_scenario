output "alb_public_sg_id" {
  description = "Security group ID for the public ALB."
  value       = aws_security_group.alb_public.id
}

output "web_sg_id" {
  description = "Security group ID for the nginx web tier."
  value       = aws_security_group.web.id
}

output "alb_internal_sg_id" {
  description = "Security group ID for the internal ALB."
  value       = aws_security_group.alb_internal.id
}

output "app_sg_id" {
  description = "Security group ID for the Node.js app tier."
  value       = aws_security_group.app.id
}

output "data_sg_id" {
  description = "Security group ID for the Aurora data tier."
  value       = aws_security_group.data.id
}

output "vpn_sg_id" {
  description = "Security group ID for the WireGuard VPN server."
  value       = aws_security_group.vpn.id
}
