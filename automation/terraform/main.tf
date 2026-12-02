terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 2.0"
    }
    vsphere = {
      source  = "terraform-provider-vsphere/vsphere"
      version = "~> 2.0"
    }
  }
}

variable "environment" {
  description = "Target environment (staging/prod)"
  type        = string
  default     = "staging"
}

variable "vault_addr" {
  description = "Vault address for OpenStack credential resolution"
  type        = string
}

variable "target_cluster" {
  description = "Cluster to provision"
  type        = string
}

variable "node_count" {
  description = "Number of nodes to provision"
  type        = number
  default     = 1
}

variable "vm_network" {
  description = "OpenStack internal network name"
  type        = string
  default     = "internal"
}

variable "vm_os_image" {
  description = "OpenStack OS image name"
  type        = string
  default     = "ubuntu-24.04"
}

variable "vm_flavor" {
  description = "OpenStack flavor for VMs"
  type        = string
  default     = "m1.medium"
}

variable "vm_username" {
  description = "SSH key pair name"
  type        = string
  default     = "default"
}

provider "openstack" {
  identity_endpoint = var.vault_addr
}

data "openstack_network" "internal" {
  name = var.vm_network
}

data "openstack_images_image" "os_image" {
  name = var.vm_os_image
}

# Vault cluster module (vsphere)
module "vault" {
  source = "./modules/vault"
  environment = var.environment
  node_count = var.target_cluster == "vault" ? var.node_count : 0
  flavor = var.vm_flavor
  image = var.vm_os_image
  network = var.vm_network
}

# Nginx edge LB module (openstack)
module "nginx_edge" {
  source = "./modules/nginx"
  environment = var.environment
  node_count = var.target_cluster == "load-balancers" ? var.node_count : 0
  flavor = var.vm_flavor
  image = var.vm_os_image
  network = var.vm_network
}

# PostgreSQL module (vsphere)
module "postgresql" {
  source = "./modules/postgresql"
  environment = var.environment
  node_count = var.target_cluster == "management" ? var.node_count : 0
  flavor = var.vm_flavor
  image = var.vm_os_image
  network = var.vm_network
}

# Redis module (openstack)
module "redis" {
  source = "./modules/redis"
  environment = var.environment
  node_count = var.target_cluster == "management" ? var.node_count : 0
  flavor = var.vm_flavor
  image = var.vm_os_image
  network = var.vm_network
}

# Legacy direct VM provisioning (for compatibility with existing CI)
resource "openstack_compute_instance_v2" "node" {
  count      = var.target_cluster == "management" ? var.node_count : 0
  name       = "${var.target_cluster}-node-${count.index + 1}"
  image_id   = data.openstack_images_image.os_image.id
  flavor_name = var.vm_flavor
  key_pair   = var.vm_username
  networks   = [
    {
      uuid = data.openstack_network.internal.id
    }
  ]
  metadata = {
    cluster = var.target_cluster
    role    = var.target_cluster
  }
}

output "new_node_ips" {
  value       = concat(openstack_compute_instance_v2.node[*].access_ip_v4, module.vault.vault_node_ips, module.nginx_edge.nginx_edge_ips, module.postgresql.postgresql_primary_ips, module.redis.redis_ips)
  description = "IPs of newly provisioned nodes"
}

output "new_node_names" {
  value       = concat(openstack_compute_instance_v2.node[*].name, module.vault.vault_node_names, module.nginx_edge.nginx_edge_names, module.postgresql.postgresql_primary_names, module.redis.redis_names)
  description = "Names of newly provisioned nodes"
}
