#!/usr/bin/env bash
# Full cycle on the libvirt host: create the VM with Terraform, configure it with Ansible, check the page.
# Extra terraform variables can be passed through TF_VAR_* (e.g. TF_VAR_domain_type=qemu).
set -euo pipefail
cd "$(dirname "$0")"

# no hardware virtualization on this host (e.g. a VM without nested KVM) -> software emulation
if [ ! -e /dev/kvm ] && [ -z "${TF_VAR_domain_type:-}" ]; then
  echo "==> /dev/kvm not found: domain_type=qemu (software emulation), 2 vCPU"
  export TF_VAR_domain_type=qemu TF_VAR_vcpu=2
fi

echo "==> base image"
bash infra/fetch-image.sh
export TF_VAR_base_volume_name="${TF_VAR_base_volume_name:-ubuntu-noble.qcow2}"

echo "==> terraform"
terraform -chdir=terraform init -input=false
terraform -chdir=terraform apply -auto-approve -input=false

echo "==> ansible"
(cd ansible && ansible-playbook site.yml)

ip=$(terraform -chdir=terraform output -raw ip)
echo "==> curl http://$ip/"
curl -fsS "http://$ip/" | grep -o '<h1>.*</h1>'
