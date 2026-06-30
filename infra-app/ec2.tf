# Creates an SSH key pair in AWS using a local public key file
resource "aws_key_pair" "my-key" {
  key_name   = "${var.env}-infra-app-key-ec2" # Name of the key pair as it will appear in AWS
  public_key = file("terra-key-ec2.pub")      # Reads the public key from the local file
  tags = {
    Environment = var.env
  }
}

# References the existing default VPC in the AWS account (every account has one)
resource "aws_default_vpc" "default" {
  tags = {
    Name = "Default VPC" # Tag to identify this VPC in the AWS console
  }
}

# Creates a Security Group — acts as a virtual firewall for the EC2 instances
resource "aws_security_group" "my_security_group" {
  name        = "${var.env}-infra-automatic-sg"                      # Name of the security group
  description = "Allow TLS inbound traffic and all outbound traffic" # Description shown in AWS console
  vpc_id      = aws_default_vpc.default.id                           # Attaches this SG to the default VPC (interpolation syntax)

  tags = {
    Name = "${var.env}-infra-automatic-sg" # Tag to identify this security group in the AWS console
  }
  dynamic "ingress" {
    for_each = [
      { port = 22, protocol = "tcp", cidr = ["0.0.0.0/0"], desc = "SSH access" },
      { port = 80, protocol = "tcp", cidr = ["0.0.0.0/0"], desc = "HTTP web traffic" },
      { port = 443, protocol = "tcp", cidr = ["0.0.0.0/0"], desc = "HTTPS secure traffic" },
      { port = 3306, protocol = "tcp", cidr = ["0.0.0.0/0"], desc = "MySQL from internal VPC" },
      { port = 27017, protocol = "tcp", cidr = ["0.0.0.0/0"], desc = "MongoDB from admin IP" }
    ]
    iterator = rule
    content {
      from_port   = rule.value.port     # Start of port range (SSH)
      to_port     = rule.value.port     # End of port range (SSH)
      protocol    = rule.value.protocol # TCP protocol required for SSH
      cidr_blocks = rule.value.cidr     # Allow from any IP address (open to internet)
      description = rule.value.desc     # Description of this rule
    }
  }
  # Inbound rule — allows SSH access from anywhere on port 22
  # ingress {
  #   from_port   = 22            # Start of port range (SSH)
  #   to_port     = 22            # End of port range (SSH)
  #   protocol    = "tcp"         # TCP protocol required for SSH
  #   cidr_blocks = ["0.0.0.0/0"] # Allow from any IP address (open to internet)
  #   description = "SSH port"    # Description of this rule
  # }

  # Inbound rule — allows HTTP web traffic from anywhere on port 80
  # ingress {
  #   from_port   = 80            # Start of port range (HTTP)
  #   to_port     = 80            # End of port range (HTTP)
  #   protocol    = "tcp"         # TCP protocol required for HTTP
  #   cidr_blocks = ["0.0.0.0/0"] # Allow from any IP address (open to internet)
  #   description = "Http port"   # Description of this rule
  # }

  # Outbound rule — allows all outbound traffic (EC2 can reach the internet freely)
  dynamic "egress" {
    for_each = [
      { port = 0, protocol = "-1", cidr = ["0.0.0.0/0"], desc = "ALL Access" }
    ]
    iterator = rule
    content {
      from_port   = rule.value.port
      to_port     = rule.value.port
      protocol    = rule.value.protocol
      cidr_blocks = rule.value.cidr
      description = rule.value.desc

    }

  }
  # egress {
  #     from_port   = 0             # 0 means all ports
  #     to_port     = 0             # 0 means all ports
  #     protocol    = "-1"          # -1 means all protocols (TCP, UDP, ICMP, etc.)
  #     cidr_blocks = ["0.0.0.0/0"] # Allow to any destination
  #     description = "All access"  # Description of this rule
  #   }
}

# Creates multiple EC2 instances using for_each — one instance per map entry
resource "aws_instance" "my-test" {
  count = var.instance_count # Alternative: Meta-argument that creates N identical instances (commented out)

  # for_each loops through a map — creates 5 instances with different instance types
  #   for_each = tomap({
  #     Ajay-micro  = "t2.micro"  # 1 vCPU, 1 GB RAM
  #     Ajay-medium = "t2.medium" # 2 vCPUs, 4 GB RAM

  #   })

  # Ensures the key pair and security group are created before the instances
  depends_on = [aws_key_pair.my-key, aws_security_group.my_security_group]

  ami                    = var.ec2_ami_id                            # OS image to use (Amazon Linux 2)
  instance_type          = var.instance_type                         # Hardware size — varies per instance (each.value is the map value)
  key_name               = aws_key_pair.my-key.key_name              # SSH key pair to attach for login
  vpc_security_group_ids = [aws_security_group.my_security_group.id] # Attach the security group created above
  #   user_data                   = file("install_nginx.sh")                  # Shell script to run on first boot (installs nginx)
  user_data_replace_on_change = true # Recreate the instance if user_data script changes

  # Configure the root EBS disk
  root_block_device {
    volume_size = var.env == "prod" ? 20 : var.ec2_default_root_storage # Ternary: if env is "prod", use 20 GB, else use var value
    volume_type = "gp3"                                                 # General Purpose SSD v3 — better performance than gp2
  }

  tags = {
    Name        = "${var.env}-infra-app-ec2" # Tag shown as the instance name in the AWS console (each.key is the map key)
    Environment = var.env
  }
}
