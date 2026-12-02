data "vsphere_datacenter" "dc" {
  name = var.datacenter
}

data "vsphere_datastore" "ds" {
  name          = var.datastore
  datacenter_id = data.vsphere_datacenter.dc.id
}

data "vsphere_resource_pool" "rp" {
  name          = var.resource_pool
  datacenter_id = data.vsphere_datacenter.dc.id
}

data "vsphere_network" "net" {
  name          = var.network
  datacenter_id = data.vsphere_datacenter.dc.id
}

data "vsphere_virtual_machine" "template" {
  name          = var.template_name
  datacenter_id = data.vsphere_datacenter.dc.id
}

resource "vsphere_virtual_machine" "vault_node" {
  count              = var.node_count
  name               = "${var.cluster_name}-node-${count.index + 1}"
  resource_pool_id   = data.vsphere_resource_pool.rp.id
  datastore_id       = data.vsphere_datastore.ds.id
  folder             = var.vm_folder
  num_cpus           = var.vm_cpu
  memory             = var.vm_memory
  guest_id           = data.vsphere_virtual_machine.template.guest_id
  scsi_type          = data.vsphere_virtual_machine.template.scsi_type
  firmware           = data.vsphere_virtual_machine.template.firmware

  network_interface {
    network_id   = data.vsphere_network.net.id
    adapter_type = data.vsphere_virtual_machine.template.network_interface_types[0]
  }

  disk {
    label            = "root"
    size             = var.vm_disk_size
    eagerly_scrub    = data.vsphere_virtual_machine.template.disks[0].eagerly_scrub
    thin_provisioned = data.vsphere_virtual_machine.template.disks[0].thin_provisioned
  }

  disk {
    label            = "vault-data"
    size             = 100
    unit_number      = 1
    eagerly_scrub    = false
    thin_provisioned = true
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  customization {
    hostname = "${var.cluster_name}-node-${count.index + 1}"

    domain = var.domain

    dns_server_list = var.dns_servers

    linux_options {
      host_name = "${var.cluster_name}-node-${count.index + 1}"
      domain    = var.domain
    }

    network_interface {}

    script       = file("${path.module}/scripts/vault-userdata.sh")
    script_args  = "--node-index=${count.index + 1} --cluster-name=${var.cluster_name} --node-count=${var.node_count} --vault-version=${var.vault_version} --consul-version=${var.consul_version} --raft-path=${var.raft_storage_path} --tls-cert=${var.tls_cert_path} --tls-key=${var.tls_key_path} --unseal-threshold=${var.unseal_threshold} --unseal-shares=${var.unseal_shares} --enable-audit=${var.enable_audit_log} --audit-path=${var.audit_log_path}"
  }

  tags = merge(var.tags, {
    Cluster = var.cluster_name
    Role    = "vault"
    Node    = "${var.cluster_name}-node-${count.index + 1}"
  })
}

resource "vsphere_virtual_machine" "vault_loadbalancer" {
  count            = var.enable_loadbalancer ? 1 : 0
  name             = "${var.cluster_name}-lb"
  resource_pool_id = data.vsphere_resource_pool.rp.id
  datastore_id     = data.vsphere_datastore.ds.id
  folder           = var.vm_folder
  num_cpus         = 2
  memory           = 2048
  guest_id         = data.vsphere_virtual_machine.template.guest_id
  scsi_type        = data.vsphere_virtual_machine.template.scsi_type
  firmware         = data.vsphere_virtual_machine.template.firmware

  network_interface {
    network_id   = data.vsphere_network.net.id
    adapter_type = data.vsphere_virtual_machine.template.network_interface_types[0]
  }

  disk {
    label            = "root"
    size             = 30
    eagerly_scrub    = data.vsphere_virtual_machine.template.disks[0].eagerly_scrub
    thin_provisioned = data.vsphere_virtual_machine.template.disks[0].thin_provisioned
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  customization {
    hostname = "${var.cluster_name}-lb"

    domain = var.domain

    dns_server_list = var.dns_servers

    linux_options {
      host_name = "${var.cluster_name}-lb"
      domain    = var.domain
    }

    network_interface {}

    script       = file("${path.module}/scripts/haproxy-userdata.sh")
    script_args  = "--cluster-name=${var.cluster_name} --node-count=${var.node_count} --domain=${var.domain}"
  }

  tags = merge(var.tags, {
    Cluster = var.cluster_name
    Role    = "vault-loadbalancer"
  })
}

variable "datacenter" {
  description = "vSphere datacenter name"
  type        = string
}

variable "vm_folder" {
  description = "vSphere VM folder path"
  type        = string
}

variable "dns_servers" {
  description = "DNS servers for VMs"
  type        = list(string)
  default     = ["10.10.0.53"]
}

variable "enable_loadbalancer" {
  description = "Deploy HAProxy load balancer in front of Vault"
  type        = bool
  default     = true
}