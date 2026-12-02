terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 2.0"
    }
  }
}

resource "openstack_compute_instance_v2" "redis_node" {
  count      = var.node_count
  name       = "redis-${count.index + 1}"
  flavor_name = var.flavor
  image_name  = var.image
  networks   = [{ uuid = var.network }]
  security_groups = var.security_groups
  key_pair   = var.ssh_key

  metadata = {
    role = "redis"
    environment = var.environment
  }
}

resource "openstack_blockstorage_volume_v2" "redis_data" {
  count   = var.node_count
  name    = "redis-data-${count.index + 1}"
  size    = var.volume_size
  type_   = "fast"
}

resource "openstack_blockstorage_attachment_v2" "redis_data_attach" {
  count       = var.node_count
  volume_id   = openstack_blockstorage_volume_v2.redis_data[count.index].id
  instance_id = openstack_compute_instance_v2.redis_node[count.index].id
}
