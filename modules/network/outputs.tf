output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "azs" {
  description = "Availability Zones in use."
  value       = local.azs
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = [for k, v in local.subnets : aws_subnet.this[k].id if v.tier == "public"]
}

output "web_subnet_ids" {
  description = "IDs of the web (nginx) subnets."
  value       = [for k, v in local.subnets : aws_subnet.this[k].id if v.tier == "web"]
}

output "app_subnet_ids" {
  description = "IDs of the app (node + internal ALB) subnets."
  value       = [for k, v in local.subnets : aws_subnet.this[k].id if v.tier == "app"]
}

output "data_subnet_ids" {
  description = "IDs of the data (Aurora) subnets."
  value       = [for k, v in local.subnets : aws_subnet.this[k].id if v.tier == "data"]
}

output "nat_public_ips" {
  description = "Public IPs of the NAT gateway(s)."
  value       = aws_eip.nat[*].public_ip
}
