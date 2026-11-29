# ---------------------------------------------------------------------------
# Compute: two Ampere A1 (ARM) nodes running k3s. Fixed private IPs so the agent
# can target the server deterministically from cloud-init.
# ---------------------------------------------------------------------------

locals {
  server_private_ip = "10.0.1.10"
  agent_private_ip  = "10.0.1.11"

  # registries.yaml wiring both nodes' containerd to OCIR with the auth token.
  # Rendered via yamlencode so the token is escaped correctly, then base64'd into
  # cloud-init to dodge any YAML quoting pitfalls.
  registries_yaml = yamlencode({
    configs = {
      (local.ocir_server) = {
        auth = {
          username = local.ocir_username
          password = oci_identity_auth_token.ocir.token
        }
      }
    }
  })
  registries_yaml_b64 = base64encode(local.registries_yaml)
}

# Strong shared join token (alphanumeric only -> safe in shell/quotes).
resource "random_string" "k3s_token" {
  length  = 48
  special = false
}

# Latest Ubuntu 22.04 image that supports the A1 (aarch64) shape.
data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_ocid
  operating_system         = var.image_operating_system
  operating_system_version = var.image_operating_system_version
  shape                    = var.instance_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_instance" "server" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_ocid
  display_name        = "k3s-node1-server"
  shape               = var.instance_shape

  dynamic "shape_config" {
    for_each = var.is_flex_shape ? [1] : []
    content {
      ocpus         = var.node_ocpus
      memory_in_gbs = var.node_memory_gb
    }
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = true
    private_ip       = local.server_private_ip
    hostname_label   = "node1"
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = 50
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
    user_data = base64encode(templatefile("${path.module}/cloudinit-server.yaml.tftpl", {
      registries_yaml_b64 = local.registries_yaml_b64
      node_ip             = local.server_private_ip
      pod_cidr            = var.pod_cidr
      service_cidr        = var.service_cidr
      k3s_token           = random_string.k3s_token.result
    }))
  }
}

resource "oci_core_instance" "agent" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_ocid
  display_name        = "k3s-node2-agent"
  shape               = var.instance_shape

  dynamic "shape_config" {
    for_each = var.is_flex_shape ? [1] : []
    content {
      ocpus         = var.node_ocpus
      memory_in_gbs = var.node_memory_gb
    }
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = true
    private_ip       = local.agent_private_ip
    hostname_label   = "node2"
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = 50
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
    user_data = base64encode(templatefile("${path.module}/cloudinit-agent.yaml.tftpl", {
      registries_yaml_b64 = local.registries_yaml_b64
      node_ip             = local.agent_private_ip
      server_ip           = local.server_private_ip
      k3s_token           = random_string.k3s_token.result
    }))
  }

  # Not strictly required (the agent script waits for the API), but makes the
  # dependency explicit.
  depends_on = [oci_core_instance.server]
}
