# 1. IAM Role & Profile for Greengrass
resource "aws_iam_role" "greengrass_role" {
  name = "TMG-Greengrass-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "greengrass_admin" {
  role       = aws_iam_role.greengrass_role.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_iam_instance_profile" "greengrass_profile" {
  name = "TMG-Greengrass-Instance-Profile"
  role = aws_iam_role.greengrass_role.name
}

# 2. Security Group
resource "aws_security_group" "on_prem_sg" {
  name   = "tmg-on-prem-device-sg"
  vpc_id = aws_vpc.on_prem.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 3. The "Vehicle" Node (EC2)
resource "aws_instance" "edge_node" {
  ami                    = "ami-060e277c0d4cce553" # Amazon Linux 2023 in ap-southeast-1
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.on_prem_sub.id
  vpc_security_group_ids = [aws_security_group.on_prem_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.greengrass_profile.name
  
  # Updated to match your new manual key name
  key_name               = "edge-node-1-green-grass"

  user_data_replace_on_change = true

  user_data = <<-EOF
              #!/bin/bash
              # Update and Install Dependencies
              yum update -y
              yum install -y java-11-amazon-corretto-devel python3-pip unzip
              
              # Download Greengrass Nucleus
              curl -s https://d2s8p88vqu9w66.cloudfront.net/releases/greengrass-nucleus-latest.zip > greengrass-nucleus-latest.zip
              unzip greengrass-nucleus-latest.zip -d GreengrassInstaller

              # Install and Provision
              sudo -E java -Droot="/greengrass/v2" -Dlog.store=FILE \
                -jar ./GreengrassInstaller/lib/Greengrass.jar \
                --aws-region ap-southeast-1 \
                --thing-name TMG-Edge-Node-01 \
                --thing-group-name TMG-Vehicles \
                --component-default-user ggc_user:ggc_group \
                --provision true \
                --setup-system-service true \
                --deploy-dev-tools true
              EOF

  tags = {
    Name = "TMG-Edge-Node-01"
    Role = "Greengrass-Core"
  }
}