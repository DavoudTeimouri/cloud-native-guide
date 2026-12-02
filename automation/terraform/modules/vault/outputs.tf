output "vault_node_ips" {
  value = openstack_compute_instance_v2.vault_node[*].access_ip_v4
}

output "vault_node_names" {
  value = openstack_compute_instance_v2.vault_node[*].name
}

output "vault_node_floating_ips" {
  value = openstack_networking_floatingip_v2.vault_node_fip[*].floating_ip_address
}
