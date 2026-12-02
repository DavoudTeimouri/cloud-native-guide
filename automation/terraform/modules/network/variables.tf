variable "environment" {
  description = "Target environment (staging/prod)"
  type        = string
  default     = "staging"
}

variable "network_cidr" {
  description = "VPC network CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "dmz_cidr" {
  description = "DMZ subnet CIDR"
  type        = string
  default     = "10.60.0.0/24"
}

variable "management_cidr" {
  description = "Management subnet CIDR"
  type        = string
  default     = "10.20.0.0/24"
}

variable "workload_cidr" {
  description = "Workload subnet CIDR"
  type        = string
  default     = "10.30.0.0/24"
}

variable "storage_cidr" {
  description = "Storage subnet CIDR"
  type        = string
  default     = "10.40.0.0/24"
}

variable "database_cidr" {
  description = "Database subnet CIDR"
  type        = string
  default     = "10.80.0.0/24"
}

variable "bastion_cidr" {
  description = "Bastion host CIDR (SSH access source)"
  type        = string
  default     = "0.0.0.0/0"
}
