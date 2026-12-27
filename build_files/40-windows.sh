#!/usr/bin/env bash
# Windows programs and games: double-click .exe/.msi opens with rok-run (umu-launcher + Proton),
# "Game Stores" installs Epic/GOG/Ubisoft/EA/Battle.net. Relies on Bazzite's steam, lutris, umu-launcher.
set -euo pipefail

for bin in umu-run lutris steam kdialog flatpak; do
    command -v "${bin}" >/dev/null || { echo "40-windows: ${bin} missing from the base image" >&2; exit 1; }
done
chmod 0755 /usr/bin/rok-run /usr/bin/rok-games /usr/bin/rok-iso

# Default handler for Windows files (no other handler exists in the image; this makes it explicit).
cat >> /etc/xdg/mimeapps.list <<'LIST'
application/x-ms-dos-executable=rok-run.desktop
application/x-msdownload=rok-run.desktop
application/x-msi=rok-run.desktop
application/x-ms-shortcut=rok-run.desktop
application/x-bat=rok-run.desktop
application/vnd.microsoft.portable-executable=rok-run.desktop
application/x-cd-image=rok-iso.desktop
application/x-iso9660-image=rok-iso.desktop
application/vnd.efi.iso=rok-iso.desktop
application/x-openvpn-profile=org.rokos.VpnImport.desktop
LIST
chmod 0755 /usr/bin/rok-vpn-import /usr/libexec/rok/rok-unifi-endpoint
# Bazzite makes Bazaar the .flatpakref handler; ours replaces it (one key, no duplicate).
sed -i '/^application\/vnd.flatpak.ref=/d' /etc/xdg/mimeapps.list
# Downloaded Linux programs open the ROK "Install" window (rok-install): AppImage, rpm, deb.
# Shell scripts (.sh/.run) and .tar.* archives too: a .tar.gz that is not a program opens in Ark as before.
cat >> /etc/xdg/mimeapps.list <<'LIST'
application/vnd.appimage=org.rokos.Install.desktop
application/x-iso9660-appimage=org.rokos.Install.desktop
application/x-rpm=org.rokos.Install.desktop
application/x-redhat-package-manager=org.rokos.Install.desktop
application/vnd.debian.binary-package=org.rokos.Install.desktop
application/x-deb=org.rokos.Install.desktop
application/x-apple-diskimage=org.rokos.Install.desktop
application/vnd.flatpak.ref=org.rokos.Install.desktop
application/vnd.flatpak=org.rokos.Install.desktop
application/vnd.snap=org.rokos.Install.desktop
application/x-shellscript=org.rokos.Install.desktop
application/x-makeself=org.rokos.Install.desktop
application/x-compressed-tar=org.rokos.Install.desktop;org.kde.ark.desktop
application/x-xz-compressed-tar=org.rokos.Install.desktop;org.kde.ark.desktop
application/x-bzip-compressed-tar=org.rokos.Install.desktop;org.kde.ark.desktop
application/x-bzip2-compressed-tar=org.rokos.Install.desktop;org.kde.ark.desktop
application/x-zstd-compressed-tar=org.rokos.Install.desktop;org.kde.ark.desktop
LIST
update-desktop-database /usr/share/applications

# GOG (rok-gog): gogdl, Heroic Games Launcher's GOG downloader (GPL-3.0, a Python zipapp that runs on
# the system Python). Pinned release, checked by SHA-256 before it goes into the image.
GOGDL_VERSION=1.4.1
GOGDL_SHA256=685d550ee0ccc509e368da375822a44226206ffe39c5ed1bb8967014aab3dd2c
curl -fsSL --retry 3 -o /usr/libexec/rok/gogdl \
    "https://github.com/Heroic-Games-Launcher/heroic-gogdl/releases/download/v${GOGDL_VERSION}/gogdl_linux_x86_64"
echo "${GOGDL_SHA256}  /usr/libexec/rok/gogdl" | sha256sum -c - \
    || { echo "40-windows: gogdl checksum mismatch" >&2; rm -f /usr/libexec/rok/gogdl; exit 1; }
chmod 0755 /usr/libexec/rok/gogdl /usr/bin/rok-gog
# gogdl unpacks a small helper (xdelta3) into $XDG_CACHE_HOME on first run; at build time there is no
# home folder, so the check uses a temporary cache (users' own ~/.cache is used at run time).
GOGDL_CACHE=$(mktemp -d)
XDG_CACHE_HOME="${GOGDL_CACHE}" /usr/libexec/rok/gogdl --version | grep -qx "${GOGDL_VERSION}" \
    || { echo "40-windows: gogdl does not run on this Python" >&2; rm -rf "${GOGDL_CACHE}"; exit 1; }
rm -rf "${GOGDL_CACHE}"

# Steam: Windows games work without settings. Every Steam start (menu, steam:// links, Big Picture)
# goes through Bazzite's /usr/bin/bazzite-steam; rok-steam-setup runs first and turns on Steam Play
# for all titles (Proton Experimental) plus per-game fixes from /usr/share/rok/compat/steam-games.tsv.
chmod 0755 /usr/libexec/rok/rok-steam-setup /usr/libexec/rok/rok-steam-games-watch /usr/libexec/rok/rok-launcher-games-watch /usr/bin/rok-epic
if ! grep -q rok-steam-setup /usr/bin/bazzite-steam; then
    sed -i '1a [ -x /usr/libexec/rok/rok-steam-setup ] && /usr/libexec/rok/rok-steam-setup || true' /usr/bin/bazzite-steam
fi
grep -q '^\[ -x /usr/libexec/rok/rok-steam-setup \]' /usr/bin/bazzite-steam \
    || { echo "40-windows: could not hook rok-steam-setup into bazzite-steam" >&2; exit 1; }
grep -q 'bazzite-steam' /usr/share/applications/steam.desktop \
    || { echo "40-windows: steam.desktop no longer starts bazzite-steam; move the Steam hook" >&2; exit 1; }
echo "40-windows: rok-run is the default for .exe/.msi/.lnk/.bat, rok-iso for .iso"
