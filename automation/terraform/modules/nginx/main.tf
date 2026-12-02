terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 2.0"
    }
  }
}

resource "openstack_compute_instance_v2" "nginx_edge" {
  count      = var.node_count
  name       = "nginx-edge-${count.index + 1}"
  flavor_name = var.flavor
  image_name  = var.image
  networks   = [{ uuid = var.network }]
  security_groups = var.security_groups
  key_pair   = var.ssh_key

  metadata = {
    role = "nginx-edge-lb"
    environment = var.environment
  }
}

resource "openstack_networking_floatingip_v2" "nginx_edge_fip" {
  count      = var.node_count
  pool       = var.floating_ip_pool
  port_id    = openstack_compute_instance_v2.nginx_edge[count.index].network.0.port_id
}
