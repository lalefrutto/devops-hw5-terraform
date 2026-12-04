terraform {
  required_version = ">= 1.5"

  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.8.3"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "libvirt" {
  # qemu:///system            - libvirt on the same machine (local hypervisor VM)
  # qemu+tcp://localhost:16509/system - teacher's server through an SSH tunnel to the libvirt socket
  uri = var.libvirt_uri
}
