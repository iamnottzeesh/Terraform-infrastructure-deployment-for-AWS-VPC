resource "aws_vpc" "practice_vpc" {
  cidr_block           = "100.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = {
    Name = "practice-vpc"
  }
}


resource "aws_internet_gateway" "practice_igw" {
  vpc_id = aws_vpc.practice_vpc.id
  tags = {
    Name = "practice-vpc-igw"
  }
}


resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.practice_vpc.id
  cidr_block              = "100.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "ap-south-1a"
  tags = {
    Name = "practice-vpc-public-subnet"
  }
}


resource "aws_subnet" "private_subnet" {
  vpc_id            = aws_vpc.practice_vpc.id
  cidr_block        = "100.0.2.0/24"
  availability_zone = "ap-south-1a"
  tags = {
    Name = "practice-vpc-private-subnet"
  }
}


resource "aws_eip" "nat_eip" {


  tags = {
    Name = "practice-vpc-nat-eip"
  }
}


resource "aws_nat_gateway" "practice_nat" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.public_subnet.id
  tags = {
    Name = "practice-vpc-nat-gateway"
  }
}


resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.practice_vpc.id
  tags = {
    Name = "practice-vpc-public-rt"
  }
}


resource "aws_route" "public_route" {
  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.practice_igw.id
}


resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}


resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.practice_vpc.id
  tags = {
    Name = "practice-vpc-private-rt"
  }
}


resource "aws_route" "private_route" {
  route_table_id         = aws_route_table.private_rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.practice_nat.id
}


resource "aws_route_table_association" "private_assoc" {
  subnet_id      = aws_subnet.private_subnet.id
  route_table_id = aws_route_table.private_rt.id
}


resource "aws_security_group" "practice_sg" {
  name        = "practice-vpc-sg"
  description = "Allow HTTP, SSH, and MySQL"
  vpc_id      = aws_vpc.practice_vpc.id


  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  ingress {
    description = "MySQL"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = ["100.0.0.0/16"]
  }


  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }


  tags = {
    Name = "practice-vpc-sg"
  }
}


resource "aws_key_pair" "vpc-key" {
  key_name   = "vpc-key"
  public_key = file("/root/.ssh/vpc-key.pub")
}


resource "aws_instance" "web_server" {
  ami                         = "ami-01ca13db604661046" # Amazon Linux 2 Mumbai region (update if needed)
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.public_subnet.id
  key_name                    = aws_key_pair.vpc-key.key_name
  vpc_security_group_ids      = [aws_security_group.practice_sg.id]
  associate_public_ip_address = true


  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd
              echo "Welcome to Practice VPC Web Server" > /var/www/html/index.html
              EOF


  tags = {
    Name = "practice-vpc-web-server"
  }
}


resource "aws_instance" "db_server" {
  ami                         = "ami-01ca13db604661046" # Amazon Linux 2 Mumbai region (update if needed)
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.private_subnet.id
  key_name                    = aws_key_pair.vpc-key.key_name
  vpc_security_group_ids      = [aws_security_group.practice_sg.id]
  associate_public_ip_address = false


  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              amazon-linux-extras install -y mariadb10.5
              systemctl start mariadb
              systemctl enable mariadb
              EOF


  tags = {
    Name = "practice-vpc-db-server"
  }
}
