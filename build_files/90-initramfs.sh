#!/usr/bin/env bash
# Rebuild the initramfs so the boot splash shows the ROK mark (Plymouth lives in the initramfs).
# Same dracut call as Bazzite's build_files/build-initramfs.sh; their signed kernel is untouched.
set -euo pipefail

KVER=$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort -V | tail -n1)
INITRAMFS="/usr/lib/modules/${KVER}/initramfs.img"

# Keep build-specific fields out of the initramfs (reproducible), as Bazzite does.
OS_RELEASE=/usr/lib/os-release
saved=$(mktemp)
cp "${OS_RELEASE}" "${saved}"
sed -Ei '/^((OSTREE_)?(IMAGE_)?VERSION|PRETTY_NAME|BUILD_ID|BOOTLOADER_NAME|IMAGE_ID)=/d' "${OS_RELEASE}"

DRACUT_NO_XATTR=1 /usr/bin/dracut --no-hostonly --kver "${KVER}" --reproducible --add fido2 -f "${INITRAMFS}"

cp "${saved}" "${OS_RELEASE}"
rm -f "${saved}"
chmod 0600 "${INITRAMFS}"
