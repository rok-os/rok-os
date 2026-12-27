#!/usr/bin/env bash
# Name the OS ROK OS everywhere a user sees it, and point updates at our image.
# Bazzite's equivalents: build_files/image-info.sh (os-release, image-info.json).
set -euo pipefail

: "${IMAGE_NAME:?}" "${IMAGE_VENDOR:?}" "${IMAGE_TAG:=latest}"

# --- os-release -------------------------------------------------------------------------------
# ID and ID_LIKE stay "bazzite"/"fedora" on purpose: Bazzite's ujust recipes, update tools and the
# bootloader paths read ID. We change only what users see (docs/DECISIONS.md, 2026-12-12).
OS_RELEASE=/usr/lib/os-release
set_key() {
    local key=$1 value=$2
    if grep -q "^${key}=" "${OS_RELEASE}"; then
        sed -i "s|^${key}=.*|${key}=\"${value}\"|" "${OS_RELEASE}"
    else
        echo "${key}=\"${value}\"" >> "${OS_RELEASE}"
    fi
}
# shellcheck disable=SC1090
VERSION_ID_BASE=$(. "${OS_RELEASE}"; echo "${VERSION_ID:-}")
set_key NAME "${OS_NAME}"
set_key PRETTY_NAME "${OS_NAME}"
set_key LOGO "rok-logo"
set_key ANSI_COLOR "0;38;2;150;138;224"
set_key DEFAULT_HOSTNAME "${OS_ID_SLUG}"
set_key HOME_URL "${HOME_URL}"
set_key DOCUMENTATION_URL "${DOCUMENTATION_URL}"
set_key SUPPORT_URL "${SUPPORT_URL}"
set_key BUG_REPORT_URL "${BUG_REPORT_URL}"
set_key VARIANT "Desktop"
set_key VARIANT_ID "${IMAGE_NAME}"
set_key BOOTLOADER_NAME "${OS_NAME}"
set_key IMAGE_ID "${IMAGE_NAME}"
echo "${OS_NAME} release ${VERSION_ID_BASE}" > /etc/system-release

# --- image-info.json: Bazzite's update and rebase tools read the image ref from here ------------
INFO=/usr/share/ublue-os/image-info.json
if [[ -f "${INFO}" ]]; then
    python3 - "${INFO}" "${IMAGE_NAME}" "${IMAGE_VENDOR}" "${IMAGE_TAG}" <<'PY'
import json, sys
path, name, vendor, tag = sys.argv[1:]
info = json.load(open(path))
info.update({
    "image-name": name,
    "image-vendor": vendor,
    "image-ref": f"ostree-image-signed:docker://ghcr.io/{vendor}/{name}",
    "image-tag": tag,
})
json.dump(info, open(path, "w"), indent=2)
PY
fi

# --- boot splash colour (watermark.png comes from system_files) --------------------------------
SPINNER=/usr/share/plymouth/themes/spinner/spinner.plymouth
if [[ -f "${SPINNER}" ]]; then
    for key in BackgroundStartColor BackgroundEndColor; do
        if grep -q "^${key}=" "${SPINNER}"; then
            sed -i "s|^${key}=.*|${key}=0x121118|" "${SPINNER}"
        else
            sed -i "/^\[two-step\]/a ${key}=0x121118" "${SPINNER}"
        fi
    done
fi
