variable "libvirt_uri" {
  description = "libvirt connection URI"
  type        = string
  default     = "qemu:///system"
}

variable "vm_name" {
  description = "Name of the VM (also its hostname)"
  type        = string
  default     = "web-vm"
}

variable "vcpu" {
  type    = number
  default = 1
}

variable "memory_mb" {
  type    = number
  default = 1024
}

variable "disk_size_gb" {
  type    = number
  default = 10
}

variable "domain_type" {
  description = "kvm when the host has /dev/kvm (hardware virtualization), qemu for pure software emulation"
  type        = string
  default     = "kvm"

  validation {
    condition     = contains(["kvm", "qemu"], var.domain_type)
    error_message = "domain_type must be kvm or qemu."
  }
}

variable "base_image_url" {
  description = "Ubuntu cloud image to download when base_volume_name is empty"
  type        = string
  default     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "base_volume_name" {
  description = "Use an image that already exists in the pool (e.g. ubuntu-noble.qcow2 on the teacher's server) instead of downloading"
  type        = string
  default     = ""
}

variable "pool" {
  type    = string
  default = "default"
}

variable "network_name" {
  type    = string
  default = "default"
}

variable "ssh_public_key_path" {
  description = "Public key put into the VM for the ansible user"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "ssh_user" {
  type    = string
  default = "ubuntu"
}

variable "ssh_jump" {
  description = "Optional ProxyJump chain for Ansible, e.g. jump@168.113.195.7,student@10.10.0.17"
  type        = string
  default     = ""
}
