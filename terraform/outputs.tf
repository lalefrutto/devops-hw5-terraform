output "vm_name" {
  value = libvirt_domain.vm.name
}

output "ip" {
  value = local.vm_ip
}

output "ssh" {
  value = var.ssh_jump == "" ? "ssh ${var.ssh_user}@${local.vm_ip}" : "ssh -J ${var.ssh_jump} ${var.ssh_user}@${local.vm_ip}"
}

output "url" {
  value = "http://${local.vm_ip}/"
}
