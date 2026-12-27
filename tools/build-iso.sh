#!/usr/bin/env bash
# Builds the ROK OS installer ISO on the owner's PC (WSL2 FedoraLinux-45, as root), from the image
# made by tools/pc-build.sh (localhost/rok-os:testing). Run from PowerShell:
#   wsl -d FedoraLinux-45 -u root -- bash /mnt/c/path/to/rok-os/tools/build-iso.sh
# Steps: live environment image (iso/Containerfile) → copy of its files + the image to install
# (container storage, installed offline by Anaconda) → squashfs → UEFI-bootable ISO.
# ISO layout follows Titanoboa's build_iso.sh (github.com/ublue-os/titanoboa, Apache-2.0).
# Output (Windows): Downloads\OS\output\rok-os.iso and rok-os-TEST.iso (the TEST one erases the
# first disk and installs without clicks, with test access; Hyper-V test VM only, never shared).
# Log: /root/iso.log
set -euo pipefail
SRC=/mnt/c/path/to/rok-os
WORK=/root/OS
OUT=${SRC}/output
PAYLOAD=localhost/rok-os:testing
LIVE=localhost/rok-os-live:testing
TARGET_REF=${TARGET_REF:-ghcr.io/rok-os/rok-os:testing}
STAGE=/var/tmp/rok-iso
LABEL=ROK-OS
exec > >(tee /root/iso.log) 2>&1

for p in squashfs-tools xorriso yq mtools dosfstools skopeo isomd5sum; do rpm -q "$p" >/dev/null || dnf -y -q install "$p"; done
podman image exists "${PAYLOAD}" || { echo "Build the image first (tools/pc-build.sh)"; exit 1; }

rsync -a --delete "${SRC}/iso/" "${WORK}/iso/"
sed -i 's/\r$//' "${WORK}"/iso/src/* "${WORK}"/iso/Containerfile
start=$(date +%s)

echo "== 1/4 live environment"
podman build --cap-add sys_admin --security-opt label=disable \
    --build-arg BASE="${PAYLOAD}" --build-arg PAYLOAD_REF="${PAYLOAD}" --build-arg TARGET_REF="${TARGET_REF}" \
    -t "${LIVE}" "${WORK}/iso"

echo "== 2/4 files of the live system + the image to install"
umount -R "${STAGE}/rootfs/var/lib/containers/storage/overlay" 2>/dev/null || true
rm -rf "${STAGE}"; mkdir -p "${STAGE}/rootfs" "${STAGE}/iso-root/LiveOS" "${STAGE}/iso-root/images/pxeboot" "${STAGE}/iso-root/boot/grub2"
mnt=$(podman image mount "${LIVE}")
cp -a "${mnt}/." "${STAGE}/rootfs/"
podman image unmount "${LIVE}" >/dev/null
rm -rf "${STAGE}/rootfs/var/lib/containers/storage"
mkdir -p "${STAGE}/rootfs/var/lib/containers/storage" "${STAGE}/runroot"
skopeo copy "containers-storage:${PAYLOAD}" \
    "containers-storage:[overlay@${STAGE}/rootfs/var/lib/containers/storage+${STAGE}/runroot]${PAYLOAD}"
rm -rf "${STAGE}/runroot"
# The overlay driver leaves its layer folder bind-mounted on itself; unmount before squashfs/cleanup.
umount -R "${STAGE}/rootfs/var/lib/containers/storage/overlay" 2>/dev/null || true

echo "== 3/4 squashfs"
R=${STAGE}/rootfs
mksquashfs "${R}" "${STAGE}/iso-root/LiveOS/squashfs.img" -noappend -e sysroot -e ostree -comp zstd -Xcompression-level 19 -mem 2G -processors 6
cp "${R}"/usr/lib/modules/*/initramfs.img "${STAGE}/iso-root/images/pxeboot/initrd.img"
cp "${R}"/usr/lib/modules/*/vmlinuz "${STAGE}/iso-root/images/pxeboot/vmlinuz"
[ -d "${R}/usr/lib/grub/i386-pc" ] && cp -aT "${R}/usr/lib/grub/i386-pc" "${STAGE}/iso-root/boot/grub2/i386-pc"
cp -aT "${R}/boot/efi/EFI" "${STAGE}/EFI"
conf=${R}/usr/lib/bootc-image-builder/iso.yaml

grub_cfg() {   # $1 = extra entry first (test ISO) or empty
    printf 'set timeout=%s\nset default="0"\nset menu_auto_hide=false\ninsmod all_video\nset gfxpayload=keep\ninsmod gzio\ninsmod part_gpt\ninsmod chain\nsearch --no-floppy --set=root -l %s\n' \
        "$(yq '.grub2.timeout // 10' <"${conf}")" "${LABEL}"
    if [[ -n "$1" ]]; then
        printf "\nmenuentry 'TEST: erase the first disk and install ROK OS' {\n  linux /images/pxeboot/vmlinuz quiet root=live:CDLABEL=%s enforcing=0 rd.live.image rok.autoinstall\n  initrd /images/pxeboot/initrd.img\n}\n" "${LABEL}"
    fi
    for i in $(yq '.grub2.entries | keys | .[]' <"${conf}"); do
        printf "\nmenuentry '%s' {\n  linux %s\n  initrd %s\n}\n" \
            "$(yq ".grub2.entries[$i].name" <"${conf}")" "$(yq ".grub2.entries[$i].linux" <"${conf}")" "$(yq ".grub2.entries[$i].initrd" <"${conf}")"
    done
}

make_iso() {   # $1 = output file, $2 = test (1) or release (0)
    local efi=${STAGE}/EFI root=${STAGE}/iso-root
    rm -f "${root}/rok-autoinstall.ks"
    if [[ "$2" == 1 ]]; then
        cp "${WORK}/iso/test/rok-autoinstall.ks" "${root}/"
        sed -i 's/\r$//' "${root}/rok-autoinstall.ks"
        grub_cfg test >"${STAGE}/grub.cfg"; sed -i 's/^set timeout=.*/set timeout=3/' "${STAGE}/grub.cfg"
    else
        grub_cfg "" >"${STAGE}/grub.cfg"
    fi
    for d in "${efi}"/* "${root}/boot/grub2"; do cp "${STAGE}/grub.cfg" "$d/grub.cfg"; done
    rm -rf "${root}/EFI"; cp -aT "${efi}" "${root}/EFI"
    rm -f "${STAGE}/uefi.img"; truncate -s 100M "${STAGE}/uefi.img"; mkfs.fat -F32 "${STAGE}/uefi.img" >/dev/null
    mcopy -i "${STAGE}/uefi.img" -s "${efi}" ::
    (cd "${STAGE}" && xorriso -as mkisofs -R -V "${LABEL}" -partition_offset 16 -appended_part_as_gpt \
        -append_partition 2 C12A7328-F81F-11D2-BA4B-00A0C93EC93B ./uefi.img \
        -iso_mbr_part_type EBD0A0A2-B9E5-4433-87C0-68B6B72699C7 \
        -e --interval:appended_partition_2:all:: -no-emul-boot -iso-level 3 -o "/var/tmp/$(basename "$1")" iso-root)
    implantisomd5 "/var/tmp/$(basename "$1")" >/dev/null
    # Checksum on the Linux side, then copy to Windows and compare sizes: under memory pressure the
    # copy to /mnt/c (9p) failed or came out short (2026-12-17), and a short ISO must never look done.
    local tmp="/var/tmp/$(basename "$1")"
    (cd /var/tmp && sha256sum "$(basename "$1")" >"$(basename "$1").sha256")
    sync; echo 1 >/proc/sys/vm/drop_caches
    if cp -f "${tmp}" "$1" && cp -f "${tmp}.sha256" "$1.sha256" && [ "$(stat -c %s "${tmp}")" = "$(stat -c %s "$1")" ]; then
        rm -f "${tmp}" "${tmp}.sha256"
    else
        rm -f "$1"
        echo "!! Copy to Windows failed; the ISO is in WSL at ${tmp}. From PowerShell:"
        echo '   robocopy \\wsl.localhost\FedoraLinux-45\var\tmp '"$(wslpath -w "$(dirname "$1")") $(basename "$1") $(basename "$1").sha256 /J"
        return 1
    fi
}

echo "== 4/4 ISO files"
mkdir -p "${OUT}"
make_iso "${OUT}/rok-os.iso" 0
make_iso "${OUT}/rok-os-TEST.iso" 1
umount -R "${STAGE}/rootfs/var/lib/containers/storage/overlay" 2>/dev/null || true
rm -rf "${STAGE}"
ls -lh "${OUT}"/rok-os*.iso
echo "ISO_MINUTES=$(( ($(date +%s) - start) / 60 ))"
echo "ISO_RC=0"
