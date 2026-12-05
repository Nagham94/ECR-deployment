data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "labs" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "controlpoint-labs-runtime-vpc"
  }
}

resource "aws_internet_gateway" "labs" {
  vpc_id = aws_vpc.labs.id

  tags = {
    Name = "controlpoint-labs-runtime-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.labs.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = false

  tags = {
    Name = "controlpoint-labs-runtime-public"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.labs.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.labs.id
  }

  tags = {
    Name = "controlpoint-labs-runtime-public"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "runtime" {
  name        = "controlpoint-labs-runtime"
  description = "Public web ingress only; administration uses SSM."
  vpc_id      = aws_vpc.labs.id

  ingress {
    description = "HTTP for Caddy and certificate validation"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS for Caddy"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Outbound access for SSM, ECR, package updates, and backups"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "controlpoint-labs-runtime"
  }
}
