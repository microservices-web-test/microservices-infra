# ---------------------------------------------------------------------------
# Networking: this codifies the VPC that was created by hand through the AWS
# console (see the ARNs captured via `aws resourcegroupstaggingapi
# get-resources`). It is written to be *imported* (see imports.tf), not
# created from scratch — every resource below maps 1:1 to a real, already
# existing object in account 341817531439 / ap-southeast-2.
# ---------------------------------------------------------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.vcn_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "Nandul-VPC-for-k3s"
  }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Nandul-Devops_proj-Internet-Gateway"
  }
}

# Public subnet — both k3s nodes' primary ENIs live here.
resource "aws_subnet" "node_subnet" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.node_subnet_cidr
  availability_zone       = var.node_subnet_az
  map_public_ip_on_launch = true

  tags = {
    Name = "my-subnet-01"
  }
}

# Two extra subnets that already exist in the VPC, reserved for a future RDS
# instance. Not used by k3s yet, but captured here so `terraform plan` matches
# reality instead of drifting.
resource "aws_subnet" "rds_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.rds_subnet_a_cidr
  availability_zone = var.rds_subnet_a_az

  tags = {
    Name = "subnet-for-rds-db"
  }
}

resource "aws_subnet" "rds_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.rds_subnet_b_cidr
  availability_zone = var.rds_subnet_b_az

  tags = {
    Name = "subnet-2-for-rds"
  }
}

# Main route table (implicit default for the VPC) — routes everything else,
# including node_subnet, to the internet gateway.
resource "aws_route_table" "main" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_main_route_table_association" "main" {
  vpc_id         = aws_vpc.main.id
  route_table_id = aws_route_table.main.id
}

# Console-named "private" route table for the RDS subnets. It still routes
# through the IGW today (console default) — kept exactly as observed rather
# than "fixed", since this repo only documents what exists.
resource "aws_route_table" "rds_subnets" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "route-table-for-private-subnet"
  }
}

resource "aws_route_table_association" "rds_a" {
  subnet_id      = aws_subnet.rds_a.id
  route_table_id = aws_route_table.rds_subnets.id
}

resource "aws_route_table_association" "rds_b" {
  subnet_id      = aws_subnet.rds_b.id
  route_table_id = aws_route_table.rds_subnets.id
}

# ---------------------------------------------------------------------------
# Security groups
# ---------------------------------------------------------------------------

# Default VPC SG — not recreated, just adopted so its (all-traffic-from-self)
# rule set is tracked instead of left unmanaged.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.main.id

  ingress {
    protocol  = "-1"
    self      = true
    from_port = 0
    to_port   = 0
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Main k3s node security group — SSH, k8s API, HTTP/S, NodePort range, plus
# all-traffic-from-self for node<->node (kubelet, flannel VXLAN, etc.).
resource "aws_security_group" "k3s_nodes" {
  name        = "Nandul-DevOps-Project-security-policies"
  description = "Allows ssh , TCP, HTTP, HTTPS  access"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH access from any device"
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = [var.allowed_cidr]
  }

  ingress {
    description = "expose kubectl access to anywhere in internet"
    protocol    = "tcp"
    from_port   = 6443
    to_port     = 6443
    cidr_blocks = [var.allowed_cidr]
  }

  ingress {
    description = "HTTP traffic (redirects to HTTPS)"
    protocol    = "tcp"
    from_port   = 80
    to_port     = 80
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS for apps and Jenkins"
    protocol    = "tcp"
    from_port   = 443
    to_port     = 443
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Kubernetes NodePort services"
    protocol    = "tcp"
    from_port   = 30000
    to_port     = 32767
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "-"
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    self        = true
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Leftover from an ECS console experiment (frontendservice on Fargate) — kept
# here only so the account's security groups aren't left undocumented.
resource "aws_security_group" "ecs_alb_external" {
  name        = "ecsALBexternal"
  description = "allows internet traffic from anywhere into the applcation load balancer "
  vpc_id      = aws_vpc.main.id

  ingress {
    protocol    = "tcp"
    from_port   = 80
    to_port     = 80
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "auth_task_internal" {
  name        = "authTaskInternalSecurityGroup"
  description = "only allows traffic coming from ALB into the auth tasks"
  vpc_id      = aws_vpc.main.id

  ingress {
    protocol        = "tcp"
    from_port       = 0
    to_port         = 65535
    security_groups = [aws_security_group.ecs_alb_external.id]
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Reserved for a future RDS instance — only reachable from the k3s node SG and
# the admin's workstation IP.
resource "aws_security_group" "rds" {
  name        = "new-for-rds"
  description = "Created by RDS management console"
  vpc_id      = aws_vpc.main.id

  ingress {
    protocol        = "tcp"
    from_port       = 5432
    to_port         = 5432
    security_groups = [aws_security_group.k3s_nodes.id]
    cidr_blocks     = ["112.134.197.73/32"]
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ---------------------------------------------------------------------------
# Elastic IP — pinned to the control-plane node so the kubeconfig server
# address (and your local ~/.kube/config) never needs to change after a stop
# / start cycle.
# ---------------------------------------------------------------------------
resource "aws_eip" "control_plane" {
  domain   = "vpc"
  instance = aws_instance.k3s_control_plane.id
}

