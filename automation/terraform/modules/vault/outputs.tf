output "vault_node_ips" {
  description = "Private IPs of Vault cluster nodes"
  value       = vsphere_virtual_machine.vault_node[*].default_ip_address
}

output "vault_node_names" {
  description = "Names of Vault cluster nodes"
  value       = vsphere_virtual_machine.vault_node[*].name
}

output "vault_node_ids" {
  description = "vSphere VM IDs of Vault nodes"
  value       = vsphere_virtual_machine.vault_node[*].id
}

output "vault_loadbalancer_ip" {
  description = "IP address of Vault load balancer (if enabled)"
  value       = var.enable_loadbalancer ? vsphere_virtual_machine.vault_loadbalancer[0].default_ip_address : null
}

output "vault_loadbalancer_name" {
  description = "Name of Vault load balancer VM (if enabled)"
  value       = var.enable_loadbalancer ? vsphere_virtual_machine.vault_loadbalancer[0].name : null
}

output "vault_cluster_endpoint" {
  description = "Vault cluster endpoint (load balancer or first node)"
  value       = var.enable_loadbalancer ? "https://${var.cluster_name}-lb.${var.domain}:8200" : "https://${var.cluster_name}-node-1.${var.domain}:8200"
}

output "vault_raft_peers" {
  description = "Raft peer addresses for Vault cluster"
  value       = [for i in range(var.node_count) : "${var.cluster_name}-node-${i + 1}.${var.domain}:8201"]
}

output "vault_unseal_config" {
  description = "Unseal configuration for cluster initialization"
  value = {
    threshold = var.unseal_threshold
    shares    = var.unseal_shares
  }
}

output "ansible_inventory_vault" {
  description = "Ansible inventory snippet for Vault nodes"
  value = formatlist("%s ansible_host=%s vault_node_index=%d", vsphere_virtual_machine.vault_node[*].name, vsphere_virtual_machine.vault_node[*].default_ip_address, range(var.node_count))
}

output "ansible_inventory_vault_lb" {
  description = "Ansible inventory snippet for Vault load balancer"
  value = var.enable_loadbalancer ? formatlist("%s ansible_host=%s", vsphere_virtual_machine.vault_loadbalancer[*].name, vsphere_virtual_machine.vault_loadbalancer[*].default_ip_address) : []
}