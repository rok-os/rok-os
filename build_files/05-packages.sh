#!/usr/bin/env bash
# Packages ROK OS adds to Bazzite. Keep this list short: the base image stays clean (CLAUDE.md).
set -euo pipefail

# Inter: the UI font (docs/DESIGN.md). Carlito/Caladea: metric-compatible with Calibri/Cambria so
# Office documents keep their layout. Fedora's Caladea package is the original 2013 build (the
# google/fonts build is ~4.5% narrower than Cambria).
dnf5 -y install \
    rsms-inter-fonts \
    google-carlito-fonts \
    google-crosextra-caladea-fonts

# Kvantum (GPL-3.0, Fedora package): the Qt widget engine that draws our ROK Glass application style
# (artwork/kvantum.py, /usr/share/Kvantum/ROKGlass{,Dark}). About 2 MB, nothing runs in the background.
dnf5 -y install kvantum

# Tray icons for downloaded Linux programs (Electron/Flutter apps from .tar.gz, .snap, AppImage builds
# that expect Ubuntu's libayatana-appindicator: LocalSend, Discord, …). About 0.5 MB, a library only.
dnf5 -y install libayatana-appindicator-gtk3

# L2TP/IPsec VPN in Settings > Network (UniFi gateways and many office routers offer it next to
# WireGuard/OpenVPN, which Bazzite already ships; Fortinet SSL VPN works through the OpenConnect plugin).
# A few MB; the IPsec service starts only while such a VPN is connected.
dnf5 -y install plasma-nm-l2tp NetworkManager-l2tp
systemctl disable ipsec.service 2>/dev/null || true

# Epic Games (rok-epic): legendary (GPL-3.0, Fedora package), the open Epic Games Store client Heroic
# builds on. A Python tool of about 1 MB; it runs only while rok-epic signs in, installs or starts a game.
dnf5 -y install legendary
legendary --version

# Windows programs: Fedora's Wine (Staging, WoW64 build, signed by Fedora, updated with the image).
# It is newer than Proton and runs Telegram, Zoom, Foxit, Git and Paint.NET, which fail on Proton 11
# (docs/COMPAT.md, DECISIONS 2026-12-16). Only the 64-bit packages: WoW64 runs 32-bit programs too.
# wine-cms = colour management (Telegram/Qt 6); gecko = HTML. About 1.6 GB on disk, nothing runs in the
# background. Proton stays for games (Steam, umu-run).
dnf5 -y install --setopt=install_weak_deps=False \
    wine-core.x86_64 wine-cms.x86_64 wine-pulseaudio.x86_64 \
    mingw32-wine-gecko mingw64-wine-gecko
/usr/bin/wine --version

# .NET for Windows programs: the official Wine Mono MSI, which rok-run installs into each new Windows
# folder. Fedora's unpacked wine-mono fails to register with Wine 11.23 (MSI error 1627), and Wine then
# asks to download it, waiting for a click. The version and SHA-256 are the ones this Wine build expects:
# both are read from its own appwiz.cpl, so a Wine update brings the matching Mono automatically.
command -v strings >/dev/null || dnf5 -y install binutils
# (no grep -m1 / head here: an early exit kills the writer with SIGPIPE, which pipefail turns into a failure)
APPWIZ=$(rpm -ql wine-core | grep 'x86_64-windows/appwiz.cpl$' | tail -1)
MONO=$(strings -el "${APPWIZ}" | grep -o 'wine-mono-[0-9.]*-x86\.msi' | sort -u | tail -1)
MONO_VER=${MONO#wine-mono-}; MONO_VER=${MONO_VER%-x86.msi}
mkdir -p /usr/share/rok/wine
curl -fsSL --retry 3 -o "/usr/share/rok/wine/${MONO}" "https://dl.winehq.org/wine/wine-mono/${MONO_VER}/${MONO}"
sum=$(sha256sum "/usr/share/rok/wine/${MONO}" | cut -d' ' -f1)
if ! strings -a "${APPWIZ}" | grep -x "${sum}" >/dev/null; then
    echo "05-packages: ${MONO} checksum ${sum} is not the one Wine expects" >&2; exit 1
fi
ln -sf "${MONO}" /usr/share/rok/wine/wine-mono.msi
echo "05-packages: ${MONO} (sha256 ${sum}) verified against Wine's own checksum"
