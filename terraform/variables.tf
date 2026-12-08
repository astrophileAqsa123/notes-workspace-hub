variable "region" {
  default = "ap-south-1"
}
variable "instance_type" {
  default = "t3.small" # t2/t3.micro is too small for app + monitoring
}
variable "public_key_path" {
  default = "~/.ssh/id_rsa.pub"
}
variable "my_ip_cidr" {
  description = "Your public IP for SSH/Grafana, e.g. 203.0.113.5/32"
  type        = string
}
