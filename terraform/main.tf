terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.0"
}

provider "aws" {
  region = var.region
}

data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64*"]
  }
}

resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  tags = { Name = "dicecamp-vpc" }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  tags = { Name = "dicecamp-public-subnet" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags = { Name = "dicecamp-igw" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "dicecamp-public-rt" }
}

resource "aws_route_table_association" "rta" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "allow" {
  name        = "dicecamp-sg"
  description = "Allow SSH, app and monitoring"
  vpc_id      = aws_vpc.main.id

  # SSH from your IP (variable)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip]
  }

  # Server app port (8080) - allow from VPC only (clients) and optionally public
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"] # internal VPC
  }

  # Client GUI (3000) accessible from internet (0.0.0.0/0)
  ingress {
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Prometheus (9090) & Grafana (3001) public access (change if you want restricted)
  ingress {
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 3001
    to_port     = 3001
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "dicecamp-sg" }
}

# Server EC2 instance
resource "aws_instance" "server" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.allow.id]
  key_name               = var.key_name
  user_data              = templatefile("${path.module}/user_data_server.sh.tpl", {
    dockerhub_user = var.dockerhub_user,
    server_image   = var.server_image_tag
  })
  tags = { Name = "dicecamp-server" }
  depends_on = [aws_internet_gateway.igw]
}

# Client EC2 instance
resource "aws_instance" "client" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.allow.id]
  key_name               = var.key_name
  user_data              = templatefile("${path.module}/user_data_client.sh.tpl", {
    dockerhub_user = var.dockerhub_user,
    client_image   = var.client_image_tag,
    server_private = aws_instance.server.private_ip
  })
  tags = { Name = "dicecamp-client" }
  depends_on = [aws_instance.server]
}

output "server_public_ip" {
  value = aws_instance.server.public_ip
}

output "client_public_ip" {
  value = aws_instance.client.public_ip
}

output "server_private_ip" {
  value = aws_instance.server.private_ip
}
