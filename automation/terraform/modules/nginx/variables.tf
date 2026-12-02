variable "node_count" {
  description = "Number of Nginx edge LB nodes"
  type        = number
  default     = 2
}

variable "flavor" {
  description = "OpenStack flavor for Nginx nodes"
  type        = string
  default     = "m1.medium"
}

variable "image" {
  description = "OpenStack image for Nginx nodes"
  type        = string
  default     = "ubuntu-24.04"
}

variable "network" {
  description = "OpenStack network ID or name"
  type        = string
  default     = "public"
}

variable "security_groups" {
  description = "Security groups for Nginx nodes"
  type        = list(string)
  default     = ["nginx-edge"]
}

variable "floating_ip_pool" {
  description = "Floating IP pool name"
  type        = string
  default     = "public"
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
