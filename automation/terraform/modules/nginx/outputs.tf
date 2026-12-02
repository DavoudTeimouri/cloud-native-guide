output "nginx_edge_ips" {
  value = openstack_compute_instance_v2.nginx_edge[*].access_ip_v4
}

output "nginx_edge_floating_ips" {
  value = openstack_networking_floatingip_v2.nginx_edge_fip[*].floating_ip_address
}

output "nginx_edge_names" {
  value = openstack_compute_instance_v2.nginx_edge[*].name
}
