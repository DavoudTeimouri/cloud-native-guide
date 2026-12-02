output "postgresql_primary_ips" {
  description = "Private IPs of PostgreSQL primary nodes"
  value       = vsphere_virtual_machine.postgresql_primary[*].default_ip_address
}

output "postgresql_primary_names" {
  description = "Names of PostgreSQL primary nodes"
  value       = vsphere_virtual_machine.postgresql_primary[*].name
}

output "postgresql_replica_ips" {
  description = "Private IPs of PostgreSQL replica nodes"
  value       = vsphere_virtual_machine.postgresql_replica[*].default_ip_address
}

output "postgresql_replica_names" {
  description = "Names of PostgreSQL replica nodes"
  value       = vsphere_virtual_machine.postgresql_replica[*].name
}

output "pgpool_ips" {
  description = "Private IPs of PgPool nodes (if enabled)"
  value       = var.enable_pgpool ? vsphere_virtual_machine.pgpool[*].default_ip_address : []
}

output "pgpool_names" {
  description = "Names of PgPool nodes (if enabled)"
  value       = var.enable_pgpool ? vsphere_virtual_machine.pgpool[*].name : []
}

output "etcd_ips" {
  description = "Private IPs of etcd nodes"
  value       = vsphere_virtual_machine.etcd[*].default_ip_address
}

output "etcd_names" {
  description = "Names of etcd nodes"
  value       = vsphere_virtual_machine.etcd[*].name
}

output "etcd_initial_cluster" {
  description = "etcd initial cluster string for bootstrap"
  value       = join(",", [for i in range(3) : "${var.cluster_name}-etcd-${i + 1}=https://${var.cluster_name}-etcd-${i + 1}.${var.domain}:2380"])
}

output "etcd_client_endpoints" {
  description = "etcd client endpoints for Patroni"
  value       = [for i in range(3) : "https://${var.cluster_name}-etcd-${i + 1}.${var.domain}:2379"]
}

output "patroni_cluster_name" {
  description = "Patroni cluster name"
  value       = var.cluster_name
}

output "postgresql_write_endpoint" {
  description = "PostgreSQL write endpoint (PgPool or primary)"
  value       = var.enable_pgpool ? "postgresql://${var.cluster_name}-pgpool.${var.domain}:5432" : "postgresql://${var.cluster_name}-primary-1.${var.domain}:5432"
}

output "postgresql_read_endpoint" {
  description = "PostgreSQL read endpoint (PgPool or replica)"
  value       = var.enable_pgpool ? "postgresql://${var.cluster_name}-pgpool.${var.domain}:5433" : "postgresql://${var.cluster_name}-replica-1.${var.domain}:5432"
}

output "ansible_inventory_postgresql_primary" {
  description = "Ansible inventory snippet for PostgreSQL primary nodes"
  value = formatlist("%s ansible_host=%s pg_role=primary pg_node_index=%d", vsphere_virtual_machine.postgresql_primary[*].name, vsphere_virtual_machine.postgresql_primary[*].default_ip_address, range(var.primary_count))
}

output "ansible_inventory_postgresql_replica" {
  description = "Ansible inventory snippet for PostgreSQL replica nodes"
  value = formatlist("%s ansible_host=%s pg_role=replica pg_node_index=%d", vsphere_virtual_machine.postgresql_replica[*].name, vsphere_virtual_machine.postgresql_replica[*].default_ip_address, range(var.replica_count))
}

output "ansible_inventory_pgpool" {
  description = "Ansible inventory snippet for PgPool nodes"
  value = var.enable_pgpool ? formatlist("%s ansible_host=%s", vsphere_virtual_machine.pgpool[*].name, vsphere_virtual_machine.pgpool[*].default_ip_address) : []
}

output "ansible_inventory_etcd" {
  description = "Ansible inventory snippet for etcd nodes"
  value = formatlist("%s ansible_host=%s etcd_node_index=%d", vsphere_virtual_machine.etcd[*].name, vsphere_virtual_machine.etcd[*].default_ip_address, range(3))
}