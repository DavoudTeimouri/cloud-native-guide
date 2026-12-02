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

resource "vsphere_virtual_machine" "postgresql_primary" {
  count              = var.primary_count
  name               = "${var.cluster_name}-primary-${count.index + 1}"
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
    label            = "pgdata"
    size             = var.data_disk_size
    unit_number      = 1
    eagerly_scrub    = false
    thin_provisioned = true
  }

  disk {
    label            = "pgwal"
    size             = var.wal_disk_size
    unit_number      = 2
    eagerly_scrub    = false
    thin_provisioned = true
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  customization {
    hostname = "${var.cluster_name}-primary-${count.index + 1}"

    domain = var.domain

    dns_server_list = var.dns_servers

    linux_options {
      host_name = "${var.cluster_name}-primary-${count.index + 1}"
      domain    = var.domain
    }

    network_interface {}

    script       = file("${path.module}/scripts/postgresql-userdata.sh")
    script_args  = "--role=primary --node-index=${count.index + 1} --cluster-name=${var.cluster_name} --primary-count=${var.primary_count} --replica-count=${var.replica_count} --pg-version=${var.postgresql_version} --patroni-version=${var.patroni_version} --etcd-version=${var.etcd_version} --data-dir=${var.data_directory} --wal-dir=${var.wal_directory} --max-connections=${var.max_connections} --shared-buffers=${var.shared_buffers} --effective-cache-size=${var.effective_cache_size} --work-mem=${var.work_mem} --maintenance-work-mem=${var.maintenance_work_mem} --enable-pitr=${var.enable_pitr} --backup-retention=${var.backup_retention_days} --backup-schedule='${var.backup_schedule}'"
  }

  tags = merge(var.tags, {
    Cluster = var.cluster_name
    Role    = "postgresql-primary"
    Node    = "${var.cluster_name}-primary-${count.index + 1}"
  })
}

resource "vsphere_virtual_machine" "postgresql_replica" {
  count              = var.replica_count
  name               = "${var.cluster_name}-replica-${count.index + 1}"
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
    label            = "pgdata"
    size             = var.data_disk_size
    unit_number      = 1
    eagerly_scrub    = false
    thin_provisioned = true
  }

  disk {
    label            = "pgwal"
    size             = var.wal_disk_size
    unit_number      = 2
    eagerly_scrub    = false
    thin_provisioned = true
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  customization {
    hostname = "${var.cluster_name}-replica-${count.index + 1}"

    domain = var.domain

    dns_server_list = var.dns_servers

    linux_options {
      host_name = "${var.cluster_name}-replica-${count.index + 1}"
      domain    = var.domain
    }

    network_interface {}

    script       = file("${path.module}/scripts/postgresql-userdata.sh")
    script_args  = "--role=replica --node-index=${count.index + 1} --cluster-name=${var.cluster_name} --primary-count=${var.primary_count} --replica-count=${var.replica_count} --pg-version=${var.postgresql_version} --patroni-version=${var.patroni_version} --etcd-version=${var.etcd_version} --data-dir=${var.data_directory} --wal-dir=${var.wal_directory} --max-connections=${var.max_connections} --shared-buffers=${var.shared_buffers} --effective-cache-size=${var.effective_cache_size} --work-mem=${var.work_mem} --maintenance-work-mem=${var.maintenance_work_mem} --enable-pitr=${var.enable_pitr} --backup-retention=${var.backup_retention_days} --backup-schedule='${var.backup_schedule}'"
  }

  tags = merge(var.tags, {
    Cluster = var.cluster_name
    Role    = "postgresql-replica"
    Node    = "${var.cluster_name}-replica-${count.index + 1}"
  })
}

resource "vsphere_virtual_machine" "pgpool" {
  count            = var.enable_pgpool ? var.pgpool_count : 0
  name             = "${var.cluster_name}-pgpool-${count.index + 1}"
  resource_pool_id = data.vsphere_resource_pool.rp.id
  datastore_id     = data.vsphere_datastore.ds.id
  folder           = var.vm_folder
  num_cpus         = var.pgpool_cpu
  memory           = var.pgpool_memory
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
    hostname = "${var.cluster_name}-pgpool-${count.index + 1}"

    domain = var.domain

    dns_server_list = var.dns_servers

    linux_options {
      host_name = "${var.cluster_name}-pgpool-${count.index + 1}"
      domain    = var.domain
    }

    network_interface {}

    script       = file("${path.module}/scripts/pgpool-userdata.sh")
    script_args  = "--cluster-name=${var.cluster_name} --primary-count=${var.primary_count} --replica-count=${var.replica_count} --domain=${var.domain}"
  }

  tags = merge(var.tags, {
    Cluster = var.cluster_name
    Role    = "pgpool"
    Node    = "${var.cluster_name}-pgpool-${count.index + 1}"
  })
}

resource "vsphere_virtual_machine" "etcd" {
  count              = 3
  name               = "${var.cluster_name}-etcd-${count.index + 1}"
  resource_pool_id   = data.vsphere_resource_pool.rp.id
  datastore_id       = data.vsphere_datastore.ds.id
  folder             = var.vm_folder
  num_cpus           = 2
  memory             = 4096
  guest_id           = data.vsphere_virtual_machine.template.guest_id
  scsi_type          = data.vsphere_virtual_machine.template.scsi_type
  firmware           = data.vsphere_virtual_machine.template.firmware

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

  disk {
    label            = "etcd-data"
    size             = 50
    unit_number      = 1
    eagerly_scrub    = false
    thin_provisioned = true
  }

  clone {
    template_uuid = data.vsphere_virtual_machine.template.id
  }

  customization {
    hostname = "${var.cluster_name}-etcd-${count.index + 1}"

    domain = var.domain

    dns_server_list = var.dns_servers

    linux_options {
      host_name = "${var.cluster_name}-etcd-${count.index + 1}"
      domain    = var.domain
    }

    network_interface {}

    script       = file("${path.module}/scripts/etcd-userdata.sh")
    script_args  = "--cluster-name=${var.cluster_name} --node-index=${count.index + 1} --node-count=3 --etcd-version=${var.etcd_version} --domain=${var.domain}"
  }

  tags = merge(var.tags, {
    Cluster = var.cluster_name
    Role    = "etcd"
    Node    = "${var.cluster_name}-etcd-${count.index + 1}"
  })
}