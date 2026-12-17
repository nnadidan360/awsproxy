output "proxy_public_ip" {
  description = "Public IP address of the SOCKS proxy"
  value       = aws_eip.proxy.public_ip
}

output "proxy_instance_id" {
  description = "EC2 Instance ID"
  value       = aws_instance.proxy.id
}

output "ssh_connection_command" {
  description = "SSH command to connect to the instance"
  value       = "ssh -i ../output/socks-proxy-key.pem ubuntu@${aws_eip.proxy.public_ip}"
}

output "socks_proxy_config" {
  description = "SOCKS5 proxy configuration"
  value = {
    host     = aws_eip.proxy.public_ip
    port     = var.socks_port
    protocol = "socks5"
  }
}

output "proxy_url" {
  description = "SOCKS5 proxy URL for configuration"
  value       = "socks5://${aws_eip.proxy.public_ip}:${var.socks_port}"
}

output "curl_test_command" {
  description = "Command to test proxy with curl"
  value       = "curl -x socks5://${var.socks_username}:${var.socks_password}@${aws_eip.proxy.public_ip}:${var.socks_port} https://ipinfo.io"
  sensitive   = true
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "subnet_id" {
  description = "Public subnet ID"
  value       = aws_subnet.public.id
}
