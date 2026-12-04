#!/usr/bin/env bash
# Makes the nginx page of the guest VM reachable from the Windows host:
#   http://<libvirt-host IP>:8080/  ->  <guest IP>:80   (the guest lives in libvirt's NAT 192.168.122.0/24)
# Run on the libvirt host after run.sh:  bash infra/expose.sh
set -euo pipefail
cd "$(dirname "$0")/.."
ip=$(terraform -chdir=terraform output -raw ip)
sudo systemctl stop hw5-expose 2>/dev/null || true
sudo systemd-run --unit hw5-expose --collect socat TCP-LISTEN:8080,fork,reuseaddr "TCP:${ip}:80"
echo "open http://$(hostname -I | awk '{print $1}'):8080/  (-> ${ip}:80)"
