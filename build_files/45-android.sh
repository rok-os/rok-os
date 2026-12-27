#!/usr/bin/env bash
# Android apps built in (owner, 2026-12-13: "already included, the user installs nothing").
# Waydroid is in Bazzite; we add its Android images (LineageOS 20, no Google apps) to
# /usr/share/waydroid-extra/images, where `waydroid init` takes them without downloading.
# rok-android-init.service runs that init once on first boot; the container starts only when an
# Android app is opened (polkit rule: no password for the active local user).
# Pinned + sha256-checked; downloads are cached in /var/cache (build cache mount).
set -euo pipefail

SYSTEM_ZIP=lineage-20.0-20260927-VANILLA-waydroid_x86_64-system.zip
SYSTEM_SHA=053552725bf4ae25e2d3f7e6f1947203294aa9d73dc17fe1f3abe646e5d3bd8a
VENDOR_ZIP=lineage-20.0-20261022-MAINLINE-waydroid_x86_64-vendor.zip
VENDOR_SHA=91663c337013145208b6c533d7e1fa2a915a9864ddc8fc56966f40cd759648ac
BASE=https://sourceforge.net/projects/waydroid/files/images

command -v waydroid >/dev/null || { echo "45-android: waydroid missing from the base image" >&2; exit 1; }

CACHE=/var/cache/rok-android
DEST=/usr/share/waydroid-extra/images
mkdir -p "${CACHE}" "${DEST}"

fetch() { # fetch <url> <file> <sha256>
    local url=$1 file=$2 sha=$3
    if [[ -f "${CACHE}/${file}" ]] && echo "${sha}  ${CACHE}/${file}" | sha256sum -c --status; then
        echo "45-android: ${file} from cache"
        return
    fi
    curl -fL --retry 5 --retry-delay 5 -o "${CACHE}/${file}.part" "${url}"
    echo "${sha}  ${CACHE}/${file}.part" | sha256sum -c --status || { echo "45-android: checksum mismatch for ${file}" >&2; exit 1; }
    mv "${CACHE}/${file}.part" "${CACHE}/${file}"
}

fetch "${BASE}/system/lineage/waydroid_x86_64/${SYSTEM_ZIP}/download" "${SYSTEM_ZIP}" "${SYSTEM_SHA}"
fetch "${BASE}/vendor/waydroid_x86_64/${VENDOR_ZIP}/download" "${VENDOR_ZIP}" "${VENDOR_SHA}"

python3 - "${CACHE}/${SYSTEM_ZIP}" "${CACHE}/${VENDOR_ZIP}" "${DEST}" <<'EOF'
import sys, zipfile
system_zip, vendor_zip, dest = sys.argv[1:4]
for z, name in ((system_zip, "system.img"), (vendor_zip, "vendor.img")):
    with zipfile.ZipFile(z) as f:
        if name not in f.namelist():
            sys.exit(f"45-android: {name} not in {z}")
        f.extract(name, dest)
EOF
chmod 0644 "${DEST}/system.img" "${DEST}/vendor.img"

chmod 0755 /usr/bin/rok-apk /usr/libexec/rok/rok-android-setup
systemctl enable rok-android-init.service
# Container off until an Android app is opened (rok-apk / the Waydroid launcher start it).
systemctl disable waydroid-container.service 2>/dev/null || true

cat >> /etc/xdg/mimeapps.list <<'LIST'
application/vnd.android.package-archive=rok-apk.desktop
LIST
update-desktop-database /usr/share/applications
echo "45-android: Android images $(du -sh "${DEST}" | cut -f1) in ${DEST}; .apk opens with rok-apk"
