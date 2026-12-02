terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 2.0"
    }
  }
}

resource "openstack_compute_instance_v2" "postgresql_primary" {
  count      = var.primary_count
  name       = "${var.cluster_name}-primary-${count.index + 1}"
  flavor_name = var.flavor
  image_name  = var.image
  networks   = [{ uuid = var.network }]
  key_pair   = var.ssh_key

  metadata = {
    role = "postgresql-primary"
    environment = var.environment
  }
}

resource "openstack_networking_floatingip_v2" "postgresql_primary_fip" {
  count      = var.primary_count
  pool       = var.floating_ip_pool
  port_id    = openstack_compute_instance_v2.postgresql_primary[count.index].network.0.port_id
}
