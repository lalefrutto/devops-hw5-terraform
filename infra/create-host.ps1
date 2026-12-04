# Prepares the hypervisor VM on Windows (Hyper-V + Multipass): libvirt/KVM + Ansible (cloud-init), Terraform, SSH key.
# Usage (from the repo root):  powershell -ExecutionPolicy Bypass -File infra\create-host.ps1 [-SkipLaunch]
param([switch]$SkipLaunch)
$ErrorActionPreference = 'Stop'
$vm = 'libvirt-host'
$tfVersion = '1.17.3'

if (-not $SkipLaunch) {
    multipass launch 24.04 --name $vm --cpus 4 --memory 6G --disk 40G --cloud-init infra/cloud-init.yaml
}

# Terraform: releases.hashicorp.com is not reachable from the VM directly, so the binary is downloaded
# on the host (through its proxy), verified by SHA-256 and copied into the VM.
$tmp = Join-Path $env:TEMP "terraform-$tfVersion"
New-Item -ItemType Directory -Force $tmp | Out-Null
$zip = "$tmp\terraform.zip"
$base = "https://releases.hashicorp.com/terraform/$tfVersion"
Invoke-WebRequest -UseBasicParsing "$base/terraform_${tfVersion}_linux_amd64.zip" -OutFile $zip
Invoke-WebRequest -UseBasicParsing "$base/terraform_${tfVersion}_SHA256SUMS" -OutFile "$tmp\SHA256SUMS"
$expected = (Select-String -Path "$tmp\SHA256SUMS" -Pattern 'linux_amd64.zip').Line.Split(' ')[0]
if ((Get-FileHash $zip -Algorithm SHA256).Hash.ToLower() -ne $expected) { throw 'terraform checksum mismatch' }
multipass transfer $zip "${vm}:/tmp/terraform.zip"
multipass exec $vm -- sudo unzip -o /tmp/terraform.zip terraform -d /usr/local/bin
multipass exec $vm -- terraform version

# SSH key of the ubuntu user on the host: Terraform puts its public part into the new VM, Ansible logs in with it
# (no double quotes inside the bash -c strings: Windows PowerShell 5.1 mangles them for native programs)
multipass exec $vm -- bash -c 'test -f ~/.ssh/id_ed25519 || ssh-keygen -q -t ed25519 -N '''' -f ~/.ssh/id_ed25519; ls -l ~/.ssh/id_ed25519.pub'

# hardware virtualization inside the VM? (nested KVM) -> otherwise use domain_type=qemu
multipass exec $vm -- bash -c 'if [ -e /dev/kvm ]; then echo /dev/kvm present: domain_type=kvm; else echo no /dev/kvm: use TF_VAR_domain_type=qemu; fi'
