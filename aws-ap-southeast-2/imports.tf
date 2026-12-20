# ---------------------------------------------------------------------------
# Terraform import blocks (Terraform >= 1.5): map every resource above to the
# real object that was created by hand through the AWS console, so that a
# future `terraform plan` / `terraform apply` ADOPTS the existing
# infrastructure into state instead of trying to create duplicates.
#
# Captured from:
#   aws resourcegroupstaggingapi get-resources ...
#   aws ec2 describe-vpcs / describe-subnets / describe-route-tables /
#       describe-security-groups / describe-instances / describe-addresses
#   aws iam get-instance-profile --instance-profile-name ec2-desribe-role
#
# Workflow once you're ready to bring this under Terraform management:
#   terraform init
#   terraform plan     # should show "N to import, 0 to add, 0 to change"
#   terraform apply    # only imports — no resources are created/destroyed
# ---------------------------------------------------------------------------

import {
  to = aws_vpc.main
  id = "vpc-0a833ff542b971b88"
}

import {
  to = aws_internet_gateway.igw
  id = "igw-0a383b48e673f0705"
}

import {
  to = aws_subnet.node_subnet
  id = "subnet-0bdb0726857cd5f44"
}

import {
  to = aws_subnet.rds_a
  id = "subnet-04cc5cb1065510328"
}

import {
  to = aws_subnet.rds_b
  id = "subnet-0d4af37433de94c41"
}

import {
  to = aws_route_table.main
  id = "rtb-087af61598ec6917c"
}

import {
  to = aws_route_table.rds_subnets
  id = "rtb-01d0dee2779daf2b8"
}

# aws_main_route_table_association does not support `import` blocks. It is
# left as a normal resource below — applying it only re-confirms the VPC's
# existing main route table (rtb-087af61598ec6917c), it does not change it.

import {
  to = aws_route_table_association.rds_a
  id = "subnet-04cc5cb1065510328/rtb-01d0dee2779daf2b8"
}

import {
  to = aws_route_table_association.rds_b
  id = "subnet-0d4af37433de94c41/rtb-01d0dee2779daf2b8"
}

import {
  to = aws_default_security_group.default
  id = "sg-0f4bafb11a641950f"
}

import {
  to = aws_security_group.k3s_nodes
  id = "sg-06985052b439d9401"
}

import {
  to = aws_security_group.ecs_alb_external
  id = "sg-09277acd22df48b7e"
}

import {
  to = aws_security_group.auth_task_internal
  id = "sg-09723258949e88667"
}

import {
  to = aws_security_group.rds
  id = "sg-09cbd147debb75c03"
}

import {
  to = aws_eip.control_plane
  id = "eipalloc-0e549b1975348c8f9"
}

import {
  to = aws_iam_role.ec2_describe
  id = "ec2-desribe-role"
}

import {
  to = aws_iam_instance_profile.ec2_describe
  id = "ec2-desribe-role"
}

import {
  to = aws_iam_role_policy_attachment.ec2_describe_readonly
  id = "ec2-desribe-role/arn:aws:iam::aws:policy/AmazonEC2ReadOnlyAccess"
}

import {
  to = aws_instance.k3s_control_plane
  id = "i-049873047426885ca"
}

import {
  to = aws_instance.k3s_worker
  id = "i-019c56255d96a5003"
}

