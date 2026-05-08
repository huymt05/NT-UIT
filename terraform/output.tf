output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_a_id" {
  value = aws_subnet.public_a.id
}

output "private_app_subnet_a_id" {
  value = aws_subnet.private_app_a.id
}

output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "wireguard_public_ip" {
  value = aws_instance.wireguard.public_ip
}

output "app_server_private_ip" {
  value = aws_instance.app_server.private_ip
}

output "radius_server_private_ip" {
  value = aws_instance.radius_server.private_ip
}

output "s3_course_storage_bucket" {
  value = aws_s3_bucket.course_storage.bucket
}

output "q3_vpn_connection_id" {
  value       = var.enable_site_to_site_vpn ? aws_vpn_connection.q3_vpn[0].id : null
  description = "Site-to-Site VPN connection ID if enabled"
}

output "research_vm_private_ip" {
  value       = aws_instance.research_vm.private_ip
  description = "Private IP of the Research VM"
}

output "research_ebs_volume_id" {
  value       = aws_ebs_volume.research_data.id
  description = "EBS volume ID attached to Research VM"
}

output "s3_gateway_endpoint_id" {
  value       = aws_vpc_endpoint.s3_gateway.id
  description = "S3 Gateway VPC Endpoint ID"
}