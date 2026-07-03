output "public_ip" {
  description = "Elastic IP of the VPN server (WireGuard endpoint)."
  value       = aws_eip.this.public_ip
}

output "instance_id" {
  description = "EC2 instance ID of the VPN server."
  value       = aws_instance.this.id
}

output "pubkey_param_name" {
  description = "SSM parameter holding the server public key."
  value       = local.pubkey_param
}
