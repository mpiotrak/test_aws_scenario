output "arn" {
  description = "ARN of the load balancer."
  value       = aws_lb.this.arn
}

output "dns_name" {
  description = "DNS name of the load balancer."
  value       = aws_lb.this.dns_name
}

output "zone_id" {
  description = "Hosted zone ID of the load balancer (for alias records)."
  value       = aws_lb.this.zone_id
}

output "target_group_arn" {
  description = "ARN of the target group (attach ASGs to this)."
  value       = aws_lb_target_group.this.arn
}

output "security_group_id" {
  description = "Security group attached to the ALB."
  value       = var.security_group_id
}
