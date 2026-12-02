variable "cluster_name" {
  description = "Name of the PostgreSQL cluster"
  type        = string
  default     = "postgresql"
}

variable "primary_count" {
  description = "Number of primary nodes (typically 1 for single-primary, >1 for multi-primary)"
  type        = number
  default     = 1
}

variable "replica_count" {
  description = "Number of replica nodes"
  type        = number
  default     = 2
}

variable "vm_cpu" {
  description = "vCPU count per PostgreSQL node"
  type        = number
  default     = 4
}

variable "vm_memory" {
  description = "Memory in MB per PostgreSQL node"
  type        = number
  default     = 16384
}

variable "vm_disk_size" {
  description = "Root disk size in GB"
  type        = number
  default     = 50
}

variable "data_disk_size" {
  description = "Data disk size in GB for PostgreSQL"
  type        = number
  default     = 500
}

variable "wal_disk_size" {
  description = "WAL disk size in GB"
  type        = number
  default     = 100
}

variable "datastore" {
  description = "vSphere datastore for VM disks"
  type        = string
}

variable "resource_pool" {
  description = "vSphere resource pool"
  type        = string
}

variable "network" {
  description = "vSphere network for PostgreSQL VMs"
  type        = string
}

variable "template_name" {
  description = "vSphere template name for Oracle Linux 9"
  type        = string
}

variable "ssh_key" {
  description = "SSH public key for ansible user"
  type        = string
}

variable "domain" {
  description = "DNS domain for PostgreSQL cluster"
  type        = string
  default     = "internal"
}

variable "postgresql_version" {
  description = "PostgreSQL version to install"
  type        = string
  default     = "16"
}

variable "patroni_version" {
  description = "Patroni version for HA"
  type        = string
  default     = "3.2.0"
}

variable "etcd_version" {
  description = "etcd version for Patroni DCS"
  type        = string
  default     = "3.5.12"
}

variable "data_directory" {
  description = "PostgreSQL data directory"
  type        = string
  default     = "/var/lib/postgresql/data"
}

variable "wal_directory" {
  description = "PostgreSQL WAL directory"
  type        = string
  default     = "/var/lib/postgresql/wal"
}

variable "backup_retention_days" {
  description = "Number of days to retain backups"
  type        = number
  default     = 30
}

variable "backup_schedule" {
  description = "Cron schedule for backups"
  type        = string
  default     = "0 2 * * *"
}

variable "enable_pitr" {
  description = "Enable Point-in-Time Recovery"
  type        = bool
  default     = true
}

variable "max_connections" {
  description = "Maximum PostgreSQL connections"
  type        = number
  default     = 500
}

variable "shared_buffers" {
  description = "PostgreSQL shared_buffers setting"
  type        = string
  default     = "4GB"
}

variable "effective_cache_size" {
  description = "PostgreSQL effective_cache_size setting"
  type        = string
  default     = "12GB"
}

variable "work_mem" {
  description = "PostgreSQL work_mem setting"
  type        = string
  default     = "64MB"
}

variable "maintenance_work_mem" {
  description = "PostgreSQL maintenance_work_mem setting"
  type        = string
  default     = "1GB"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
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

variable "enable_pgpool" {
  description = "Deploy PgPool-II for connection pooling and load balancing"
  type        = bool
  default     = true
}

variable "pgpool_cpu" {
  description = "vCPU count for PgPool nodes"
  type        = number
  default     = 2
}

variable "pgpool_memory" {
  description = "Memory in MB for PgPool nodes"
  type        = number
  default     = 4096
}

variable "pgpool_count" {
  description = "Number of PgPool nodes"
  type        = number
  default     = 2
}
variable "flavor" {
  description = "OpenStack flavor for PostgreSQL nodes"
  type        = string
  default     = "m1.medium"
}

variable "image" {
  description = "OpenStack image for PostgreSQL nodes"
  type        = string
  default     = "ubuntu-24.04"
}

variable "floating_ip_pool" {
  description = "Floating IP pool name"
  type        = string
  default     = "public"
}

variable "security_groups" {
  description = "Security groups for PostgreSQL nodes"
  type        = list(string)
  default     = ["postgresql"]
}

variable "ssh_key" {
  description = "SSH public key for ansible user"
  type        = string
}
