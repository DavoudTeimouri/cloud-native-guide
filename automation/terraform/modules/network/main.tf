terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 2.0"
    }
  }
}

# Tiered network - each tier has its own subnet
resource "openstack_networking_network_v2" "vpc" {
  name           = "${var.environment}-vpc"
  admin_state_up = true
}

resource "openstack_networking_subnet_v2" "dmz" {
  network_id = openstack_networking_network_v2.vpc.id
  cidr       = var.dmz_cidr
  name       = "${var.environment}-dmz"
}

resource "openstack_networking_subnet_v2" "management" {
  network_id = openstack_networking_network_v2.vpc.id
  cidr       = var.management_cidr
  name       = "${var.environment}-management"
}

resource "openstack_networking_subnet_v2" "workload" {
  network_id = openstack_networking_network_v2.vpc.id
  cidr       = var.workload_cidr
  name       = "${var.environment}-workload"
}

resource "openstack_networking_subnet_v2" "storage" {
  network_id = openstack_networking_network_v2.vpc.id
  cidr       = var.storage_cidr
  name       = "${var.environment}-storage"
}

resource "openstack_networking_subnet_v2" "database" {
  network_id = openstack_networking_network_v2.vpc.id
  cidr       = var.database_cidr
  name       = "${var.environment}-database"
}

# ---- Default-Deny Security Groups per Tier ----

# DMZ tier: only 443 inbound from internet, egress to management tier only
resource "openstack_networking_secgroup_v2" "dmz" {
  name        = "${var.environment}-dmz-sg"
  description = "DMZ tier — only 443 inbound from internet, egress to management tier"
  network_id  = openstack_networking_network_v2.vpc.id

  rule {
    direction         = "ingress"
    ethertype         = "IPv4"
    protocol          = "tcp"
    port_range_min    = 443
    port_range_max    = 443
    remote_ip_prefix  = "0.0.0.0/0"
  }

  rule {
    direction         = "egress"
    ethertype         = "IPv4"
    remote_group_id   = openstack_networking_secgroup_v2.management.id
  }
}

# Management tier: SSH from bastion, API from DMZ only
resource "openstack_networking_secgroup_v2" "mgmt" {
  name        = "${var.environment}-mgmt-sg"
  description = "Management tier — SSH from bastion, API from DMZ tier"
  network_id  = openstack_networking_network_v2.vpc.id

  rule {
    direction         = "ingress"
    ethertype         = "IPv4"
    protocol          = "tcp"
    port_range_min    = 22
    port_range_max    = 22
    remote_ip_prefix  = var.bastion_cidr
  }

  rule {
    direction         = "ingress"
    ethertype         = "IPv4"
    protocol          = "tcp"
    port_range_min    = 6443
    port_range_max    = 6443
    remote_group_id   = openstack_networking_secgroup_v2.dmz.id
  }
}

# Workload tier: traffic from management tier only
resource "openstack_networking_secgroup_v2" "workload" {
  name        = "${var.environment}-workload-sg"
  description = "Workload tier — management tier ingress only"
  network_id  = openstack_networking_network_v2.vpc.id

  rule {
    direction         = "ingress"
    ethertype         = "IPv4"
    remote_group_id   = openstack_networking_secgroup_v2.mgmt.id
  }

  rule {
    direction         = "egress"
    ethertype         = "IPv4"
    remote_group_id   = openstack_networking_secgroup_v2.database.id
  }
}

# Database tier: workload tier ingress only
resource "openstack_networking_secgroup_v2" "database" {
  name        = "${var.environment}-database-sg"
  description = "Database tier — workload tier ingress only"
  network_id  = openstack_networking_network_v2.vpc.id

  rule {
    direction         = "ingress"
    ethertype         = "IPv4"
    protocol          = "tcp"
    port_range_min    = 5432
    port_range_max    = 5432
    remote_group_id   = openstack_networking_secgroup_v2.workload.id
  }

  rule {
    direction         = "ingress"
    ethertype         = "IPv4"
    protocol          = "tcp"
    port_range_min    = 6379
    port_range_max    = 6379
    remote_group_id   = openstack_networking_secgroup_v2.workload.id
  }
}
