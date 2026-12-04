locals {
  ssh_public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
  use_existing   = var.base_volume_name != ""
}

# Base image: downloaded once (or an image that is already in the pool)
resource "libvirt_volume" "base" {
  count  = local.use_existing ? 0 : 1
  name   = "${var.vm_name}-base.qcow2"
  pool   = var.pool
  source = var.base_image_url
  format = "qcow2"
}

# VM disk: copy-on-write layer on top of the base image, grown to disk_size_gb
resource "libvirt_volume" "disk" {
  name             = "${var.vm_name}.qcow2"
  pool             = var.pool
  base_volume_id   = local.use_existing ? null : libvirt_volume.base[0].id
  base_volume_name = local.use_existing ? var.base_volume_name : null
  base_volume_pool = local.use_existing ? var.pool : null
  size             = var.disk_size_gb * 1024 * 1024 * 1024
}

# cloud-init: hostname, user with our SSH key and passwordless sudo (Ansible needs both)
resource "libvirt_cloudinit_disk" "init" {
  name = "${var.vm_name}-init.iso"
  pool = var.pool
  user_data = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    hostname       = var.vm_name
    ssh_user       = var.ssh_user
    ssh_public_key = local.ssh_public_key
  })
}

resource "libvirt_domain" "vm" {
  name      = var.vm_name
  type      = var.domain_type
  vcpu      = var.vcpu
  memory    = var.memory_mb
  cloudinit = libvirt_cloudinit_disk.init.id

  cpu {
    mode = var.domain_type == "kvm" ? "host-passthrough" : "custom"
  }

  disk {
    volume_id = libvirt_volume.disk.id
  }

  network_interface {
    network_name   = var.network_name
    wait_for_lease = true # terraform waits until the VM got an IP from libvirt's DHCP
  }

  console {
    type        = "pty"
    target_port = "0"
    target_type = "serial"
  }
}

locals {
  vm_ip = libvirt_domain.vm.network_interface[0].addresses[0]
}

# Inventory for Ansible is generated from the real IP of the created VM
resource "local_file" "inventory" {
  filename        = "${path.module}/../ansible/inventory.ini"
  file_permission = "0644"
  content = templatefile("${path.module}/inventory.ini.tftpl", {
    vm_name  = var.vm_name
    vm_ip    = local.vm_ip
    ssh_user = var.ssh_user
    ssh_jump = var.ssh_jump
  })
}
