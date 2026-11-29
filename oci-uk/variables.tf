# ---------------------------------------------------------------------------
# OCI provider authentication (values come from terraform.tfvars, which is
# populated from oracle_cred.env). Keep terraform.tfvars out of git.
# ---------------------------------------------------------------------------
variable "tenancy_ocid" {
  type        = string
  description = "OCID of the tenancy (root compartment)."
}

variable "user_ocid" {
  type        = string
  description = "OCID of the API user."
}

variable "fingerprint" {
  type        = string
  description = "MD5 fingerprint of the API signing key registered on the user."
}

variable "private_key_path" {
  type        = string
  description = "Local path to the API private key (.pem)."
}

variable "region" {
  type        = string
  description = "OCI region, e.g. ap-singapore-1."
}

variable "compartment_ocid" {
  type        = string
  description = "Compartment to create resources in (tenancy root is fine for free tier)."
}

# ---------------------------------------------------------------------------
# Cluster / networking knobs
# ---------------------------------------------------------------------------
variable "ssh_public_key_path" {
  type        = string
  description = "Public SSH key injected into both nodes for the 'ubuntu' user."
  default     = "./ssh_key.pub"
}

variable "allowed_cidr" {
  type        = string
  description = "CIDR allowed to reach SSH (22) and the k8s API (6443). 0.0.0.0/0 = anywhere."
  default     = "0.0.0.0/0"
}

# Ampere A1 Always-Free envelope is 4 OCPU / 24 GB total. Two nodes at 2/12 each
# consumes it exactly.
variable "node_ocpus" {
  type        = number
  default     = 2
}

variable "node_memory_gb" {
  type        = number
  default     = 12
}

variable "instance_shape" {
  type        = string
  default     = "VM.Standard.A1.Flex"
}

# Flex shapes (A1.Flex, E3/E4.Flex) require an explicit ocpus/memory shape_config;
# fixed shapes (E2.1.Micro) must NOT have one. Derived automatically below.
variable "is_flex_shape" {
  type        = bool
  default     = true
}

# Ubuntu 22.04 for aarch64.
variable "image_operating_system" {
  type    = string
  default = "Canonical Ubuntu"
}

variable "image_operating_system_version" {
  type    = string
  default = "22.04"
}

# VCN / subnet address space. Node primary NICs come from node_subnet_cidr; k3s
# runs its own overlay for pods/services (flannel defaults below) which is
# private to the cluster and never leaves the VCN.
variable "vcn_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "node_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

# k3s/flannel pod + service CIDRs (defaults; kept explicit for documentation and
# so the security list can allow them between nodes).
variable "pod_cidr" {
  type    = string
  default = "10.42.0.0/16"
}

variable "service_cidr" {
  type    = string
  default = "10.43.0.0/16"
}

# OCIR (Oracle Container Registry) private repositories to create for each app.
variable "ocir_repositories" {
  type    = list(string)
  default = ["microservices-frontend", "microservices-auth", "microservices-payment"]
}
