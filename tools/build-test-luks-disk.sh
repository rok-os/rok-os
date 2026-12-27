#!/usr/bin/env bash
# TEST ONLY: encrypted test disk like an install with "Encrypt my data" (Fedora Atomic / Anaconda
# layout: ESP, /boot, LUKS2 → btrfs), with ROK OS installed by `bootc install to-filesystem`, for the
# owner's Hyper-V VM "ROK OS Encrypted" (vTPM: tests TPM auto-unlock from Device Security at boot).
# p4 = 1 MiB BIOS boot partition: bootupd also installs GRUB for BIOS and fails without it.
# Runs as root in WSL2 Fedora 45 (tools/build-test-disk.sh built localhost/rok-os-vmtest:testing).
# Disk password: rok-test-disk (test only). Output: <repo>/output/rok-os-luks.vhdx
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
IMG=localhost/rok-os-vmtest:testing
W=/var/tmp/rok-luks
PASS=rok-test-disk
for p in cryptsetup gdisk dosfstools xfsprogs btrfs-progs qemu-img; do rpm -q "$p" >/dev/null || dnf -y -q install "$p"; done
modprobe dm_crypt

# Fresh test image from the local registry + test access layer (same as build-test-disk.sh).
podman pull --tls-verify=false 192.0.2.10:5000/rok-os:testing
sed -i 's/\r$//' "${REPO}"/tools/vmtest/*
podman build --tls-verify=false -t "${IMG}" "${REPO}/tools/vmtest"

cleanup() {
    set +e
    umount -R "${W}/mnt" 2>/dev/null
    cryptsetup close rokroot 2>/dev/null
    [[ -n "${LOOP:-}" ]] && losetup -d "${LOOP}"
}
trap cleanup EXIT

rm -rf "${W}"; mkdir -p "${W}/mnt"
truncate -s 64G "${W}/disk.raw"
sgdisk -Z -n4:0:+1M -t4:ef02 -c4:BIOS -n1:0:+600M -t1:ef00 -c1:EFI -n2:0:+1G -t2:8300 -c2:boot -n3:0:0 -t3:8309 -c3:root "${W}/disk.raw" >/dev/null
LOOP=$(losetup -fP --show "${W}/disk.raw")
udevadm settle 2>/dev/null || sleep 2
mkfs.vfat -F32 -n EFI "${LOOP}p1" >/dev/null
mkfs.xfs -q -L boot "${LOOP}p2"
BOOT_UUID=$(blkid -s UUID -o value "${LOOP}p2"); EFI_UUID=$(blkid -s UUID -o value "${LOOP}p1")
printf '%s' "${PASS}" | cryptsetup luksFormat -q --type luks2 --key-file=- "${LOOP}p3"
LUKS_UUID=$(cryptsetup luksUUID "${LOOP}p3")
printf '%s' "${PASS}" | cryptsetup open --key-file=- "${LOOP}p3" rokroot
mkfs.btrfs -q -L fedora /dev/mapper/rokroot

M="${W}/mnt"
mount /dev/mapper/rokroot "${M}"
mkdir -p "${M}/boot"; mount "${LOOP}p2" "${M}/boot"
mkdir -p "${M}/boot/efi"; mount "${LOOP}p1" "${M}/boot/efi"

podman run --rm --privileged --pid=host --security-opt label=type:unconfined_t \
    -v /dev:/dev -v /var/lib/containers:/var/lib/containers -v "${M}:/target" "${IMG}" \
    bootc install to-filesystem --generic-image --skip-fetch-check \
        --target-imgref 192.0.2.10:5000/rok-os:testing \
        --karg "rd.luks.uuid=luks-${LUKS_UUID}"         --karg "rd.luks.key=${LUKS_UUID}=/rok-test.key:UUID=${BOOT_UUID}" /target

# TEST ONLY bootstrap so nobody has to type the password: a key file on the unencrypted /boot
# (rd.luks.key above). The TPM test removes both: rpm-ostree kargs --delete rd.luks.key=...,
# rm /boot/rok-test.key, cryptsetup luksRemoveKey with the key file.
mount -o remount,rw "${M}"; mount -o remount,rw "${M}/boot"
printf '%s' "${PASS}" > "${M}/boot/rok-test.key"; chmod 0400 "${M}/boot/rok-test.key"

# bootc install writes no fstab/crypttab: add them like the installer does (boot, ESP, LUKS).
for D in "${M}"/ostree/deploy/*/deploy/*/; do
    [[ -d "${D}etc" ]] || continue
    cat >> "${D}etc/fstab" <<EOF
UUID=${BOOT_UUID} /boot xfs defaults 0 0
UUID=${EFI_UUID} /boot/efi vfat umask=0077,shortname=winnt 0 2
EOF
    echo "luks-${LUKS_UUID} UUID=${LUKS_UUID} none discard" >> "${D}etc/crypttab"
    echo "patched ${D}"
done
sync
umount -R "${M}"
cryptsetup close rokroot
losetup -d "${LOOP}"; LOOP=""
mkdir -p "${REPO}/output"
qemu-img convert -O vhdx -o subformat=dynamic "${W}/disk.raw" "${REPO}/output/rok-os-luks.vhdx"
rm -rf "${W}"
ls -lh "${REPO}/output/rok-os-luks.vhdx"
echo "LUKS UUID ${LUKS_UUID}, password ${PASS}"
