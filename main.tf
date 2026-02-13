############################################
# Get Default VPC
############################################
data "aws_vpc" "default" {
  default = true
}

############################################
# Get Default Subnets
############################################
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

############################################
# Security Group
############################################
module "sg" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "~> 5.0"

  name        = "demo-sg"
  description = "Security group for Netflix server"
  #vpc_id      = data.aws_vpc.default.id

  ingress_with_cidr_blocks = [
    {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      description = "HTTP"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      description = "HTTPS"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      description = "SSH"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      description = "Jenkins"
      cidr_blocks = "0.0.0.0/0"
    },
    {
      from_port   = 9000
      to_port     = 9000
      protocol    = "tcp"
      description = "SonarQube"
      cidr_blocks = "0.0.0.0/0"
    }
  ]

  egress_rules = ["all-all"]
}

############################################
# EC2 Instance
############################################
module "ec2_instance" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "~> 5.0"

  name = "demo"

  instance_type          = var.instance_type
  ami                    = var.ami
  key_name               = var.key_pair
  #subnet_id              = data.aws_subnets.default.ids[0]
  vpc_security_group_ids = [module.sg.security_group_id]

  monitoring = true
  user_data  = file("userdata.sh")

  root_block_device = [
    {
      volume_size           = 25
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true
    }
  ]

  tags = {
    Terraform   = "true"
    Environment = "dev"
    Name        = "demo"
  }
}

############################################
# Elastic IP
############################################
resource "aws_eip" "eip" {
  instance = module.ec2_instance.id
  domain   = "vpc"

  tags = {
    Name = "demo-eip"
  }
}
