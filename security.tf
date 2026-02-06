# security.tf

resource "aws_security_group" "vehicle_sim_sg" {
  name        = "tmg-vehicle-sim-sg"
  description = "Allow outbound traffic for IoT telemetry"
  vpc_id      = aws_vpc.main.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH Access restricted to your specific IPv6 address
  ingress {
    from_port        = 22
    to_port          = 22
    protocol         = "tcp"
    # Note the /128 for a single specific IPv6 address
    ipv6_cidr_blocks = ["2407:c00:6007:1b6a:f960:d9b5:e80f:12ad/128"] 
  }

  tags = { Name = "tmg-security-group" }
}