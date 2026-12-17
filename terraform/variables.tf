variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1"
  
  validation {
    condition     = can(regex("^(us|eu|ap|sa|ca|me|af)-(east|west|north|south|central|northeast|southeast)-[1-9]$", var.aws_region))
    error_message = "Must be a valid AWS region (e.g., us-east-1, us-west-1, us-west-2)."
  }
}

variable "project_name" {
  description = "Project name for resource tagging"
  type        = string
  default     = "socks-proxy"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ssh_public_key" {
  description = "SSH public key for EC2 access"
  type        = string
}

variable "socks_username" {
  description = "Username for SOCKS5 proxy authentication"
  type        = string
  sensitive   = true
}

variable "socks_password" {
  description = "Password for SOCKS5 proxy authentication"
  type        = string
  sensitive   = true
}

variable "socks_port" {
  description = "Port for SOCKS5 proxy"
  type        = number
  default     = 1080
}

variable "ssh_port" {
  description = "Port for SSH access"
  type        = number
  default     = 22
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH into the instance"
  type        = string
  default     = "0.0.0.0/0"
}

variable "allowed_socks_cidr" {
  description = "CIDR block allowed to use SOCKS proxy"
  type        = string
  default     = "0.0.0.0/0"
}
