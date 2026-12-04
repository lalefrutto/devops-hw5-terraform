#!/usr/bin/env bash
# Puts the Ubuntu 24.04 cloud image into the libvirt pool as "ubuntu-noble.qcow2" (like on the teacher's server).
# Downloading 600 MB in one request from Terraform broke on this network ("unexpected EOF"), so the image is
# fetched here with resume + retries and checked against the official SHA256SUMS.
# Run on the libvirt host:  bash infra/fetch-image.sh
set -euo pipefail

BASE_URL="${BASE_URL:-https://cloud-images.ubuntu.com/noble/current}"
FILE="noble-server-cloudimg-amd64.img"
VOLUME="${VOLUME:-ubuntu-noble.qcow2}"
POOL_DIR="/var/lib/libvirt/images"
CACHE="${HOME}/.cache/cloud-images"

if virsh -c qemu:///system vol-info --pool default "$VOLUME" >/dev/null 2>&1; then
  echo "volume $VOLUME already in pool default"
  exit 0
fi

mkdir -p "$CACHE"
cd "$CACHE"
curl -fsSL --retry 10 --retry-all-errors -o SHA256SUMS "$BASE_URL/SHA256SUMS"
echo "==> downloading $FILE (resumable)"
until curl -fL --retry 10 --retry-all-errors --retry-delay 3 -C - -o "$FILE" "$BASE_URL/$FILE"; do
  echo "download interrupted, resuming..."; sleep 3
done
grep " \*\?$FILE\$" SHA256SUMS | sed 's/ \*/  /' | sha256sum -c -

sudo install -m 0644 "$FILE" "$POOL_DIR/$VOLUME"
virsh -c qemu:///system pool-refresh default >/dev/null
virsh -c qemu:///system vol-info --pool default "$VOLUME"
