# vpc.tf

# 1. The VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "tmg-vpc" }
}

# 2. Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "tmg-igw" }
}

# 3. Public Subnets (AZ-A and AZ-B)
resource "aws_subnet" "public" {
  count                   = 2
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.${count.index + 1}.0/24"
  availability_zone       = "ap-southeast-1${count.index == 0 ? "a" : "b"}"
  map_public_ip_on_launch = true

  tags = { Name = "tmg-public-subnet-${count.index + 1}" }
}

# 4. Private Subnets (AZ-A and AZ-B)
resource "aws_subnet" "private" {
  count             = 2
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.${count.index + 10}.0/24" # 10.0.10.0 and 10.0.11.0
  availability_zone = "ap-southeast-1${count.index == 0 ? "a" : "b"}"

  tags = { Name = "tmg-private-subnet-${count.index + 1}" }
}

# 5. Route Table for Public Subnets
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = { Name = "tmg-public-rt" }
}

resource "aws_route_table_association" "public_assoc" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}