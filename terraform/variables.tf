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
  description = "Who may reach SSH (22) and Grafana (3000). Default 0.0.0.0/0 = anyone (demo setting, because the home IP keeps changing). SSH still needs your private key; Grafana needs its password. To lock down: -var my_ip_cidr=YOUR.IP/32"
  type        = string
  default     = "0.0.0.0/0"
}