terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
}

provider "aws" {
  region = var.region
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_key_pair" "deployer" {
  key_name   = "notes-app-key"
  public_key = file(var.public_key_path)
}

resource "aws_security_group" "notes" {
  name        = "notes-app-sg"
  description = "SSH, HTTP, Grafana"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "notes" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.deployer.key_name
  vpc_security_group_ids = [aws_security_group.notes.id]

  root_block_device {
    volume_size = 20
  }

  tags = { Name = "notes-app" }

  # "most_recent" AMI changes over time; without this Terraform would REPLACE
  # the server (and wipe its data) whenever Ubuntu publishes a new image.
  lifecycle {
    ignore_changes = [ami]
  }
}

# Fixed public IP: stays the same after stop/start
resource "aws_eip" "notes" {
  instance = aws_instance.notes.id
  domain   = "vpc"
  tags     = { Name = "notes-app" }
}