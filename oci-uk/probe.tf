# NON-DESTRUCTIVE ARM capacity probe for uk-london-1.
#
# Launches a single throwaway ARM A1 instance to definitively test whether
# Oracle has free Ampere capacity. Unlike the capacity-report API, an actual
# launch attempt is authoritative.
#
# Toggled via `probe_enabled` so it is never part of a normal apply. The
# availability domain is selectable so we can sweep all three ADs.

variable "probe_enabled" {
  type    = bool
  default = false
}

variable "probe_ocpus" {
  type    = number
  default = 2
}

variable "probe_memory_gb" {
  type    = number
  default = 12
}

# Index into the region's availability domain list (0, 1, 2 for uk-london-1).
variable "probe_ad_index" {
  type    = number
  default = 0
}

# Latest Ubuntu 22.04 image for the ARM (aarch64) shape.
data "oci_core_images" "ubuntu_arm_probe" {
  compartment_id           = var.compartment_ocid
  operating_system         = var.image_operating_system
  operating_system_version = var.image_operating_system_version
  shape                    = "VM.Standard.A1.Flex"
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

resource "oci_core_instance" "arm_probe" {
  count               = var.probe_enabled ? 1 : 0
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[var.probe_ad_index].name
  compartment_id      = var.compartment_ocid
  display_name        = "arm-capacity-probe"
  shape               = "VM.Standard.A1.Flex"

  shape_config {
    ocpus         = var.probe_ocpus
    memory_in_gbs = var.probe_memory_gb
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.public.id
    assign_public_ip = true
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu_arm_probe.images[0].id
    boot_volume_size_in_gbs = 50
  }

  metadata = {
    ssh_authorized_keys = file(var.ssh_public_key_path)
  }
}

output "arm_probe_public_ip" {
  value = var.probe_enabled && length(oci_core_instance.arm_probe) > 0 ? oci_core_instance.arm_probe[0].public_ip : null
}

output "availability_domains" {
  value = [for ad in data.oci_identity_availability_domains.ads.availability_domains : ad.name]
}
