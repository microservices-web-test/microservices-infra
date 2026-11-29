# ---------------------------------------------------------------------------
# OCIR: private container repositories + an auth token the nodes use to pull.
# ---------------------------------------------------------------------------

# Object-storage namespace is the top-level path segment for every OCIR image:
#   <region-key>.ocir.io/<namespace>/<repo>:<tag>
data "oci_objectstorage_namespace" "ns" {
  compartment_id = var.tenancy_ocid
}

# The user's login name is the second half of the OCIR docker username
# (<namespace>/<username>). For IDCS/federated users this may already include a
# domain prefix; the computed value is exported as an output so we can verify it
# at docker-login time.
data "oci_identity_user" "me" {
  user_id = var.user_ocid
}

# One auth token used as the docker/registries.yaml password. Value is only
# available at creation and is stored (sensitive) in state.
resource "oci_identity_auth_token" "ocir" {
  user_id     = var.user_ocid
  description = "k3s OCIR pull token (managed by terraform)"
}

# Private repositories, one per microservice.
resource "oci_artifacts_container_repository" "repo" {
  for_each       = toset(var.ocir_repositories)
  compartment_id = var.compartment_ocid
  display_name   = each.value
  is_public      = false
}

locals {
  # Region key for the OCIR endpoint. ap-singapore-1 -> sin.ocir.io.
  region_key_map = {
    "ap-singapore-1" = "sin"
    "us-ashburn-1"   = "iad"
    "us-phoenix-1"   = "phx"
    "uk-london-1"    = "lhr"
    "eu-frankfurt-1" = "fra"
    "ap-mumbai-1"    = "bom"
    "ap-tokyo-1"     = "nrt"
    "ap-sydney-1"    = "syd"
  }
  ocir_server    = "${lookup(local.region_key_map, var.region, "sin")}.ocir.io"
  ocir_namespace = data.oci_objectstorage_namespace.ns.namespace
  # OCIR docker username. Adjust the output if login fails (federated users may
  # need "<namespace>/oracleidentitycloudservice/<email>").
  ocir_username = "${local.ocir_namespace}/${data.oci_identity_user.me.name}"
}
