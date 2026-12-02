output "postgresql_primary_ips" {
  value = openstack_compute_instance_v2.postgresql_primary[*].access_ip_v4
}

output "postgresql_primary_names" {
  value = openstack_compute_instance_v2.postgresql_primary[*].name
}

output "postgresql_primary_floating_ips" {
  value = openstack_networking_floatingip_v2.postgresql_primary_fip[*].floating_ip_address
}
