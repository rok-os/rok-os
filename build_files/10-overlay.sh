#!/usr/bin/env bash
# Copy system_files/ over / and install our own tools. Runs after packages, so our config files
# win over anything a package ships (e.g. Bazzite's /etc/xdg/kdeglobals).
set -euo pipefail

cp -a "${CTX}/system_files/." /

install -Dm0755 "${CTX}/rok/rok-selftest/rok-selftest" /usr/bin/rok-selftest

# Refresh caches for the files we added.
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
fc-cache -f >/dev/null 2>&1 || true
