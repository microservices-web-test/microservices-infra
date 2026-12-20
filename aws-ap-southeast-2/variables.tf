# ---------------------------------------------------------------------------
# Region / account
# ---------------------------------------------------------------------------
variable "region" {
  type        = string
  description = "AWS region hosting the k3s cluster."
  default     = "ap-southeast-2"
}

# ---------------------------------------------------------------------------
# Networking — matches the console-created VPC exactly (see README for the
# `aws ec2 describe-*` commands used to capture these values).
# ---------------------------------------------------------------------------
variable "vcn_cidr" {
  type        = string
  description = "VPC CIDR block."
  default     = "10.0.0.0/16"
}

variable "node_subnet_cidr" {
  type        = string
  description = "Public subnet the k3s nodes' primary NICs live in (my-subnet-01)."
  default     = "10.0.1.0/24"
}

variable "node_subnet_az" {
  type    = string
  default = "ap-southeast-2a"
}

variable "rds_subnet_a_cidr" {
  type        = string
  description = "subnet-for-rds-db — reserved for a future RDS instance, unused by k3s today."
  default     = "10.0.2.0/24"
}

variable "rds_subnet_a_az" {
  type    = string
  default = "ap-southeast-2a"
}

variable "rds_subnet_b_cidr" {
  type        = string
  description = "subnet-2-for-rds — reserved for a future RDS instance, unused by k3s today."
  default     = "10.0.3.0/24"
}

variable "rds_subnet_b_az" {
  type    = string
  default = "ap-southeast-2b"
}

variable "allowed_cidr" {
  type        = string
  description = "CIDR allowed to reach SSH (22) and the k8s API (6443). 0.0.0.0/0 = anywhere (matches current console config)."
  default     = "0.0.0.0/0"
}

variable "pod_cidr" {
  type    = string
  default = "10.42.0.0/16"
}

variable "service_cidr" {
  type    = string
  default = "10.43.0.0/16"
}

# ---------------------------------------------------------------------------
# Compute — two x86_64 k3s nodes on Ubuntu 24.04 (noble), m7i-flex.large.
# ---------------------------------------------------------------------------
variable "instance_type" {
  type    = string
  default = "m7i-flex.large"
}

variable "ami_id" {
  type        = string
  description = "Canonical Ubuntu 24.04 (noble) amd64 AMI currently running on both nodes."
  default     = "ami-02929a2256f3ab695"
}

variable "root_volume_size_gb" {
  type    = number
  default = 20
}

variable "control_plane_key_name" {
  type        = string
  description = "Existing EC2 key pair (console-created) used by the control-plane node."
  default     = "k3s-control-panel-key"
}

variable "worker_key_name" {
  type        = string
  description = "Existing EC2 key pair (console-created) used by the worker node."
  default     = "worker-node-key_pair"
}

