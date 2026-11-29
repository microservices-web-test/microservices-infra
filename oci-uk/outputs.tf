output "server_public_ip" {
  description = "Public IP of node1 (k3s server / control plane). kubectl + SSH here."
  value       = oci_core_instance.server.public_ip
}

output "server_private_ip" {
  value = oci_core_instance.server.private_ip
}

output "agent_public_ip" {
  description = "Public IP of node2 (k3s agent / workers)."
  value       = oci_core_instance.agent.public_ip
}

output "agent_private_ip" {
  value = oci_core_instance.agent.private_ip
}

output "ssh_server" {
  value = "ssh -i ./ssh_key ubuntu@${oci_core_instance.server.public_ip}"
}

output "ssh_agent" {
  value = "ssh -i ./ssh_key ubuntu@${oci_core_instance.agent.public_ip}"
}

output "fetch_kubeconfig_hint" {
  description = "Pull the kubeconfig from the server and point it at the public IP."
  value       = "scp -i ./ssh_key ubuntu@${oci_core_instance.server.public_ip}:/etc/rancher/k3s/k3s.yaml ./kubeconfig && sed -i 's/127.0.0.1/${oci_core_instance.server.public_ip}/' ./kubeconfig"
}

output "ocir_server" {
  description = "OCIR registry endpoint for docker login / image tags."
  value       = local.ocir_server
}

output "ocir_docker_username" {
  description = "Username for 'docker login <ocir_server>'. If login fails for a federated user, try prefixing with 'oracleidentitycloudservice/'."
  value       = local.ocir_username
}

output "ocir_namespace" {
  value = local.ocir_namespace
}

output "ocir_repositories" {
  description = "Full image paths (append :tag)."
  value       = [for r in var.ocir_repositories : "${local.ocir_server}/${local.ocir_namespace}/${r}"]
}

output "ocir_auth_token" {
  description = "OCIR auth token (also the docker login password)."
  value       = oci_identity_auth_token.ocir.token
  sensitive   = true
}
