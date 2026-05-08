variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-1"
}

variable "project_name" {
  description = "Do An Thiet Ke Mang Nhom 12"
  type        = string
  default     = "nt-uit-nhom12"
}

variable "vpc_cidr" {
  description = "Khoi CIDR cho VPC chinh"
  type        = string
  default     = "10.30.0.0/16"
}

variable "admin_public_ip" {
  description = "Dia chi IP public de ssh( what's my ip), format x.x.x.x/32"
  type        = string
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key"
  type        = string
  default     = "./nt-uit-key.pub"
}

variable "enable_site_to_site_vpn" {
  description = "Bat AWS Site-to-Site VPN cho chi nhanh Q3"
  type        = bool
  default     = false
}

variable "q3_public_ip" {
  description = "Public IP of Q3 branch router/firewall"
  type        = string
  default     = ""
}

variable "q3_cidr" {
  description = "CIDR block chi nhanh Q3"
  type        = string
  default     = "10.2.0.0/16"
}

variable "main_campus_cidr" {
  description = "CIDR block Main"
  type        = string
  default     = "10.1.0.0/16"
}