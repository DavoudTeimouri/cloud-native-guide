output "redis_ips" {
  value = openstack_compute_instance_v2.redis_node[*].access_ip_v4
}

output "redis_names" {
  value = openstack_compute_instance_v2.redis_node[*].name
}

output "redis_volume_ids" {
  value = openstack_blockstorage_volume_v2.redis_data[*].id
}
