# ---------------------------------------------------------------------------
# Networking: a VCN with a single public subnet that both k3s nodes live in.
# The nodes get public IPs (API/SSH open per allowed_cidr); pods/services run on
# the private flannel overlay inside the VCN.
# ---------------------------------------------------------------------------

# Availability domains in the region (A1 capacity varies per AD).
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

resource "oci_core_vcn" "vcn" {
  compartment_id = var.compartment_ocid
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "k3s-vcn"
  dns_label      = "k3svcn"
}

resource "oci_core_internet_gateway" "igw" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn.id
  display_name   = "k3s-igw"
  enabled        = true
}

resource "oci_core_route_table" "public_rt" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn.id
  display_name   = "k3s-public-rt"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.igw.id
  }
}

resource "oci_core_security_list" "sl" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.vcn.id
  display_name   = "k3s-sl"

  # Allow all egress.
  egress_security_rules {
    protocol    = "all"
    destination = "0.0.0.0/0"
  }

  # SSH.
  ingress_security_rules {
    protocol = "6" # TCP
    source   = var.allowed_cidr
    tcp_options {
      min = 22
      max = 22
    }
  }

  # Kubernetes API server.
  ingress_security_rules {
    protocol = "6"
    source   = var.allowed_cidr
    tcp_options {
      min = 6443
      max = 6443
    }
  }

  # HTTP / HTTPS for ingress / app traffic.
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 80
      max = 80
    }
  }
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 443
      max = 443
    }
  }

  # NodePort range (for exposing services directly during testing).
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 30000
      max = 32767
    }
  }

  # Jenkins UI/CI on node1 (direct access, no SSH tunnel).
  # NOTE: 0.0.0.0/0 exposes the Jenkins login to the internet. Tighten `source`
  # to your own IP (e.g. "x.x.x.x/32") once you know it, for better security.
  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 8080
      max = 8080
    }
  }

  # Everything inside the VCN can talk to everything (node<->node, kubelet 10250,
  # etc.).
  ingress_security_rules {
    protocol = "all"
    source   = var.vcn_cidr
  }

  # Flannel VXLAN overlay between nodes.
  ingress_security_rules {
    protocol = "17" # UDP
    source   = var.vcn_cidr
    udp_options {
      min = 8472
      max = 8472
    }
  }

  # Ping.
  ingress_security_rules {
    protocol = "1" # ICMP
    source   = "0.0.0.0/0"
    icmp_options {
      type = 3
      code = 4
    }
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = var.compartment_ocid
  vcn_id                     = oci_core_vcn.vcn.id
  cidr_block                 = var.node_subnet_cidr
  display_name               = "k3s-public-subnet"
  dns_label                  = "k3snodes"
  route_table_id             = oci_core_route_table.public_rt.id
  security_list_ids          = [oci_core_security_list.sl.id]
  prohibit_public_ip_on_vnic = false
}
