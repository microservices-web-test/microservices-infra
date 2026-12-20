output "control_plane_public_ip" {
  description = "Public IP (Elastic IP) of the k3s control-plane node. kubectl + SSH here."
  value       = aws_eip.control_plane.public_ip
}

output "control_plane_private_ip" {
  value = aws_instance.k3s_control_plane.private_ip
}

output "worker_public_ip" {
  description = "Public IP of the k3s worker node (auto-assigned, changes on stop/start)."
  value       = aws_instance.k3s_worker.public_ip
}

output "worker_private_ip" {
  value = aws_instance.k3s_worker.private_ip
}

output "ssh_control_plane" {
  value = "ssh -i ~/.ssh/k3s-control-panel-key.pem ubuntu@${aws_eip.control_plane.public_ip}"
}

output "ssh_worker" {
  value = "ssh -i ~/.ssh/worker-node-key_pair.pem ubuntu@${aws_instance.k3s_worker.public_ip}"
}

output "fetch_kubeconfig_hint" {
  description = "Pull the kubeconfig from the control-plane node and point it at the Elastic IP."
  value       = "scp -i ~/.ssh/k3s-control-panel-key.pem ubuntu@${aws_eip.control_plane.public_ip}:/etc/rancher/k3s/k3s.yaml ~/.kube/config && sed -i 's/127.0.0.1/${aws_eip.control_plane.public_ip}/' ~/.kube/config"
}

output "vpc_id" {
  value = aws_vpc.main.id
}

output "node_subnet_id" {
  value = aws_subnet.node_subnet.id
}

