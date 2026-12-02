variable "cluster_name" {
  description = "Name of the Redis cluster"
  type        = string
  default     = "redis"
}

variable "master_count" {
  description = "Number of Redis master nodes (shards)"
  type        = number
  default     = 3
}

variable "replica_per_master" {
  description = "Number of replicas per master"
  type        = number
  default     = 1
}

variable "vm_cpu" {
  description = "vCPU count per Redis node"
  type        = number
  default     = 4
}

variable "vm_memory" {
  description = "Memory in MB per Redis node"
  type        = number
  default     = 16384
}

variable "vm_disk_size" {
  description = "Root disk size in GB"
  type        = number
  default     = 30
}

variable "data_disk_size" {
  description = "Data disk size in GB for Redis"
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
  description = "vSphere network for Redis VMs"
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
  description = "DNS domain for Redis cluster"
  type        = string
  default     = "internal"
}

variable "redis_version" {
  description = "Redis version to install"
  type        = string
  default     = "7.4.0"
}

variable "redis_port" {
  description = "Redis server port"
  type        = number
  default     = 6379
}

variable "cluster_bus_port" {
  description = "Redis cluster bus port"
  type        = number
  default     = 16379
}

variable "data_directory" {
  description = "Redis data directory"
  type        = string
  default     = "/var/lib/redis"
}

variable "maxmemory" {
  description = "Redis maxmemory setting (e.g., 12gb)"
  type        = string
  default     = "12gb"
}

variable "maxmemory_policy" {
  description = "Redis maxmemory-policy setting"
  type        = string
  default     = "allkeys-lru"
}

variable "aof_enabled" {
  description = "Enable AOF persistence"
  type        = bool
  default     = true
}

variable "rdb_enabled" {
  description = "Enable RDB snapshots"
  type        = bool
  default     = true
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

variable "enable_sentinel" {
  description = "Deploy Redis Sentinel for HA (non-cluster mode)"
  type        = bool
  default     = false
}

variable "sentinel_count" {
  description = "Number of Sentinel nodes"
  type        = number
  default     = 3
}

variable "sentinel_cpu" {
  description = "vCPU count for Sentinel nodes"
  type        = number
  default     = 1
}

variable "sentinel_memory" {
  description = "Memory in MB for Sentinel nodes"
  type        = number
  default     = 1024
}

variable "environment" {
  description = "Target environment (staging/prod)"
  type        = string
  default     = "staging"
}

variable "ssh_key" {
  description = "SSH public key for ansible user"
  type        = string
}
