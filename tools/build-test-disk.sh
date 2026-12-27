#!/usr/bin/env bash
# TEST ONLY: VHDX for the owner's Hyper-V VM with the disk layout of a real install
# (disk_config/disk-btrfs-test.toml) from the local registry image + test access (tools/vmtest).
# Runs as root in WSL2 Fedora 45 on the owner's PC (needs x86-64-v3; the Proxmox host is v2).
# Output: <repo>/output/rok-os-btrfs.vhdx
#
# Why not an ISO yet: bootc-image-builder's container is CentOS-based (its rpm cannot read Fedora 45
# packages) and Fedora's image-builder only makes installer ISOs from a separate installer image
# ("bootc-installer"). Our os-release keeps ID=bazzite, so the builder gets Fedora 45 repos.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
FEDORA=https://dl.fedoraproject.org/pub/fedora/linux
OUT=/var/tmp/rok-disk
for p in image-builder qemu-img; do rpm -q "$p" >/dev/null || dnf -y -q install "$p"; done
rm -rf "${OUT}"; mkdir -p "${OUT}"
podman pull --tls-verify=false 192.0.2.10:5000/rok-os:testing
sed -i 's/\r$//' "${REPO}"/tools/vmtest/*
podman build --tls-verify=false -t localhost/rok-os-vmtest:testing "${REPO}/tools/vmtest"
image-builder build raw \
    --bootc-ref localhost/rok-os-vmtest:testing \
    --bootc-target-ref 192.0.2.10:5000/rok-os:testing \
    --bootc-default-fs btrfs \
    --blueprint "${REPO}/disk_config/disk-btrfs-test.toml" \
    --force-repo "${FEDORA}/releases/45/Everything/x86_64/os/" \
    --force-repo "${FEDORA}/updates/45/Everything/x86_64/" \
    --output-dir "${OUT}" --output-name rok-os-btrfs --progress verbose
RAW=$(find "${OUT}" -name '*.raw' | head -1)
mkdir -p "${REPO}/output"
qemu-img convert -O vhdx -o subformat=dynamic "${RAW}" "${REPO}/output/rok-os-btrfs.vhdx"
rm -rf "${OUT}"
ls -lh "${REPO}/output/rok-os-btrfs.vhdx"
