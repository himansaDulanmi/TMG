# on_prem_sim.tf

# 1. The "On-Prem" Network (Different CIDR to avoid overlap)
resource "aws_vpc" "on_prem" {
  cidr_block           = "172.16.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "tmg-on-prem-sim" }
}

# 2. On-Prem Subnet (Where the Greengrass device lives)
resource "aws_subnet" "on_prem_sub" {
  vpc_id                  = aws_vpc.on_prem.id
  cidr_block              = "172.16.1.0/24"
  map_public_ip_on_launch = true # So you can SSH into your 'Edge' device
  availability_zone       = "ap-southeast-1a"

  tags = { Name = "tmg-on-prem-subnet" }
}

# 3. Internet Gateway for the simulated "On-Prem" 
# (In reality, this would be the on-prem router's public IP)
resource "aws_internet_gateway" "on_prem_igw" {
  vpc_id = aws_vpc.on_prem.id
  tags   = { Name = "tmg-on-prem-igw" }
}

# 4. Route Table for On-Prem
resource "aws_route_table" "on_prem_rt" {
  vpc_id = aws_vpc.on_prem.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.on_prem_igw.id
  }

  tags = { Name = "tmg-on-prem-rt" }
}

resource "aws_route_table_association" "on_prem_assoc" {
  subnet_id      = aws_subnet.on_prem_sub.id
  route_table_id = aws_route_table.on_prem_rt.id
}