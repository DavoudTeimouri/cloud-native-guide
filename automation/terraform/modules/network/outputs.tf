output "network_id" {
  value       = openstack_networking_network_v2.vpc.id
  description = "VPC network ID"
}

output "dmz_subnet_id" {
  value       = openstack_networking_subnet_v2.dmz.id
  description = "DMZ subnet ID"
}

output "management_subnet_id" {
  value       = openstack_networking_subnet_v2.management.id
  description = "Management subnet ID"
}

output "workload_subnet_id" {
  value       = openstack_networking_subnet_v2.workload.id
  description = "Workload subnet ID"
}

output "storage_subnet_id" {
  value       = openstack_networking_subnet_v2.storage.id
  description = "Storage subnet ID"
}

output "database_subnet_id" {
  value       = openstack_networking_subnet_v2.database.id
  description = "Database subnet ID"
}

output "dmz_security_group_id" {
  value       = openstack_networking_secgroup_v2.dmz.id
  description = "DMZ security group ID"
}

output "mgmt_security_group_id" {
  value       = openstack_networking_secgroup_v2.mgmt.id
  description = "Management security group ID"
}

output "workload_security_group_id" {
  value       = openstack_networking_secgroup_v2.workload.id
  description = "Workload security group ID"
}

output "database_security_group_id" {
  value       = openstack_networking_secgroup_v2.database.id
  description = "Database security group ID"
}
