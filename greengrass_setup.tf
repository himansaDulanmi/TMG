# greengrass_setup.tf

# 1. Create the IoT Thing for the Greengrass Core
resource "aws_iot_thing" "greengrass_core" {
  name = "TMG_Edge_Node_01"
  
  attributes = {
    Location = "Vehicle_Fleet_Alpha"
    Role     = "Edge_Gateway"
  }
}

# 2. Greengrass requires specific permissions to manage components
resource "aws_iam_role" "greengrass_tes_role" {
  name = "TMG_Greengrass_TES_Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "credentials.iot.amazonaws.com" }
    }]
  })
}

# 3. Attach standard Greengrass IoT Role Policy
resource "aws_iam_role_policy_attachment" "greengrass_v2_policy" {
  role       = aws_iam_role.greengrass_tes_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGreengrassResourceAccessRolePolicy"
}