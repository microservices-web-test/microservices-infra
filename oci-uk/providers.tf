terraform {
  required_version = ">= 1.5.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 6.0"
    }
    # Used to mint a strong shared k3s join token so the server and agent can
    # authenticate to each other without us hand-copying /var/lib/rancher secrets.
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# OCI provider authenticated with the API key downloaded from the OCI console.
# All values come from oracle_cred.env (see terraform.tfvars). The fingerprint
# is the MD5 fingerprint of the public half of private_key_path as registered
# on the user under Identity > Users > API Keys.
provider "oci" {
  tenancy_ocid     = var.tenancy_ocid
  user_ocid        = var.user_ocid
  fingerprint      = var.fingerprint
  private_key_path = var.private_key_path
  region           = var.region
}
