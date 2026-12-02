variable "cluster_name" {
  description = "Name of the Vault cluster"
  type        = string
  default     = "vault"
}

variable "node_count" {
  description = "Number of Vault nodes (3 or 5 for HA)"
  type        = number
  default     = 3
}

variable "vm_cpu" {
  description = "vCPU count per Vault node"
  type        = number
  default     = 4
}

variable "vm_memory" {
  description = "Memory in MB per Vault node"
  type        = number
  default     = 8192
}

variable "vm_disk_size" {
  description = "Root disk size in GB"
  type        = number
  default     = 50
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
  description = "vSphere network for Vault VMs"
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
  description = "DNS domain for Vault cluster"
  type        = string
  default     = "internal"
}

variable "vault_version" {
  description = "Vault version to install"
  type        = string
  default     = "1.17.2"
}

variable "consul_version" {
  description = "Consul version for storage backend"
  type        = string
  default     = "1.18.1"
}

variable "raft_storage_path" {
  description = "Path for Raft storage on VM"
  type        = string
  default     = "/opt/vault/data"
}

variable "tls_cert_path" {
  description = "Path to TLS certificate on VM"
  type        = string
  default     = "/opt/vault/tls/vault.crt"
}

variable "tls_key_path" {
  description = "Path to TLS private key on VM"
  type        = string
  default     = "/opt/vault/tls/vault.key"
}

variable "unseal_threshold" {
  description = "Number of unseal keys required"
  type        = number
  default     = 3
}

variable "unseal_shares" {
  description = "Total number of unseal key shares"
  type        = number
  default     = 5
}

variable "enable_audit_log" {
  description = "Enable Vault audit logging"
  type        = bool
  default     = true
}

variable "audit_log_path" {
  description = "Path for audit log file"
  type        = string
  default     = "/var/log/vault_audit.log"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
variable "floating_ip_pool" {
  description = "Floating IP pool name"
  type        = string
  default     = "public"
}

variable "flavor" {
  description = "OpenStack flavor for Vault nodes"
  type        = string
  default     = "m1.medium"
}

variable "image" {
  description = "OpenStack image for Vault nodes"
  type        = string
  default     = "ubuntu-24.04"
}

variable "environment" {
  description = "Target environment (staging/prod)"
  type        = string
  default     = "staging"
}
