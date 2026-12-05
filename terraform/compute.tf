resource "aws_vpc" "cloudsentinel" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "cloudsentinel-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.cloudsentinel.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "cloudsentinel-public-subnet"
  }
}

resource "aws_internet_gateway" "cloudsentinel" {
  vpc_id = aws_vpc.cloudsentinel.id

  tags = {
    Name = "cloudsentinel-igw"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.cloudsentinel.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cloudsentinel.id
  }

  tags = {
    Name = "cloudsentinel-public-rt"
  }
}

resource "aws_route_table_association" "public_subnet" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "normal" {
  name        = "cloudsentinel-normal-sg"
  description = "Normal access security group for the CloudSentinel target."
  vpc_id      = aws_vpc.cloudsentinel.id

  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress is allowed for the normal target; ingress is limited to SSH above.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cloudsentinel-normal-sg"
  }
}

resource "aws_security_group" "quarantine" {
  name        = "cloudsentinel-quarantine-sg"
  description = "Isolation security group with no inbound rules."
  vpc_id      = aws_vpc.cloudsentinel.id

  # Intentionally no ingress blocks: this group isolates inbound traffic.
  # Explicit egress keeps the security group valid and permits no outbound traffic.
  egress = []

  tags = {
    Name = "cloudsentinel-quarantine-sg"
  }
}

resource "aws_instance" "target" {
  ami                    = "ami-12345678" # Dummy AMI accepted by LocalStack.
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.normal.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  tags = {
    Name = "cloudsentinel-target"
  }
}
