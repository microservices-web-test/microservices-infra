# ---------------------------------------------------------------------------
# Compute: two x86_64 nodes running k3s (console-created, not cloud-init
# bootstrapped by this Terraform — see README for how k3s was installed by
# hand). Key pairs already exist in the account; looked up via data sources
# rather than created, so Terraform never holds/regenerates private key
# material it was never given.
# ---------------------------------------------------------------------------

data "aws_ami" "ubuntu_noble" {
  owners = ["099720109477"] # Canonical
  filter {
    name   = "image-id"
    values = [var.ami_id]
  }
}

data "aws_key_pair" "control_plane" {
  key_name = var.control_plane_key_name
}

data "aws_key_pair" "worker" {
  key_name = var.worker_key_name
}

resource "aws_instance" "k3s_control_plane" {
  ami                    = data.aws_ami.ubuntu_noble.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.node_subnet.id
  vpc_security_group_ids = [aws_security_group.k3s_nodes.id]
  key_name               = data.aws_key_pair.control_plane.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2_describe.name

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 2
  }

  tags = {
    Name = "k3s-control-plane"
  }
}

resource "aws_instance" "k3s_worker" {
  ami                    = data.aws_ami.ubuntu_noble.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.node_subnet.id
  vpc_security_group_ids = [aws_security_group.k3s_nodes.id]
  key_name               = data.aws_key_pair.worker.key_name

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size_gb
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  tags = {
    Name = "k3s-worker-node"
  }
}


