#!/usr/bin/env bash
# ROK OS clean defaults: nothing runs in the background unless the user needs it.
# Measured on the test VM (2026-12-12, docs/baseline.md); every change is in docs/DECISIONS.md.
set -euo pipefail

PRESET=/usr/lib/systemd/system-preset/10-rok.preset
mkdir -p "$(dirname "${PRESET}")"
: > "${PRESET}"

# off <unit> <reason> — disable now and keep it off through `systemctl preset` (lower file number wins).
off() {
    local unit=$1
    printf 'disable %s\n' "${unit}" >> "${PRESET}"
    if systemctl list-unit-files --no-legend "${unit}" | grep -q .; then
        systemctl disable "${unit}" >/dev/null 2>&1 || true
        echo "35-services: off ${unit} ($2)"
    fi
}

off rpm-ostree-countme.timer "Fedora usage counting: no telemetry rule"
off dnf-makecache.timer "refreshes dnf metadata; useless on an image-based system"
off ModemManager.service "mobile-broadband modems only; ~10 MB RAM always"
off input-remapper.service "key remapping daemon for all users; optional (Settings > Extras)"
off brew-setup.service "unpacks Homebrew (220 MB) into /home on first boot; developer tool"
# Round 3 (2026-12-16, owner: "optimise to the bone, best possible security").
off ds-inhibit.service "PlayStation touchpad helper, ~20 MB as root; udev starts it when a Sony controller appears (70-rok-ds-inhibit.rules)"
off systemd-homed.service "portable home areas; ROK OS uses normal accounts (and AD), ~8 MB plus an extra login path"
off systemd-homed-activate.service "goes with systemd-homed"
off nfs-client.target "NFS client helpers (rpc.gssd, gssproxy, ~13 MB); NFS mounts still start what they need"

# Per-user autostarts we do not want at login (the apps still work when opened).
hide() {
    local f=/etc/xdg/autostart/$1
    if [[ -e "${f}" ]] && ! grep -q '^Hidden=true' "${f}"; then
        printf '%s\n' "Hidden=true" >> "${f}"
        echo "35-services: autostart hidden $1 ($2)"
    fi
}
hide geoclue-demo-agent.desktop "location agent; privacy, apps ask when they need location"
hide org.kde.kdeconnect.daemon.desktop "phone link daemon (~60 MB); starts when KDE Connect is opened"
hide input-remapper-autoload.desktop "goes with input-remapper.service"

# The KDE Connect tray icon starts kdeconnectd (~65 MB, listens on the network) for every user,
# even with the autostart hidden. Show the icon only while the daemon runs (Plasma's own mechanism
# for tray icons); opening KDE Connect starts the daemon and brings the icon back.
KDEC=/usr/share/plasma/plasmoids/org.kde.kdeconnect/metadata.json
if [[ -f "${KDEC}" ]]; then
    python3 - "${KDEC}" <<'PYEOF'
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding="utf-8"))
d["X-Plasma-DBusActivationService"] = "org.kde.kdeconnect"
json.dump(d, open(p, "w", encoding="utf-8"), indent=4, ensure_ascii=False)
PYEOF
    echo "35-services: KDE Connect tray icon only while the daemon runs"
fi

# Round 2 (2026-12-13, owner: "beat Fedora/CachyOS or at least match them"; measured on VM 111:
# idle 1164 → 1114 MiB used, boot 26.0 s → 17.1/18.4 s).
# cardwire (Bazzite): GPU switching daemon for laptops with two GPUs; ~65 MB as root on every PC.
# Run it only when the PC has more than one GPU.
mkdir -p /usr/lib/systemd/system/cardwired.service.d
cat > /usr/lib/systemd/system/cardwired.service.d/50-rok.conf <<'EOF'
# ROK OS: only useful with two GPUs (hybrid laptops, iGPU + dGPU).
[Service]
ExecCondition=/bin/sh -c '[ "$(ls -d /sys/class/drm/card[0-9]* 2>/dev/null | grep -cE "card[0-9]+$")" -gt 1 ]'
EOF
# Baloo file indexing: ~50 MB plus disk and CPU work in the background. Dolphin search still works
# (searches the folder directly); the user can turn indexing on in System Settings > Search.
cat > /etc/xdg/baloofilerc <<'EOF'
[Basic Settings]
Indexing-Enabled=false
EOF
# Global menu proxy (we ship no global menu) and the UnifiedPush distributor (push notifications
# for a few KDE chat apps, none installed by default): ~55 MB per session.
systemctl --global mask plasma-gmenudbusmenuproxy.service kunifiedpush-distributor.service
echo "35-services: cardwired only with 2+ GPUs, Baloo indexing off, gmenu proxy + UnifiedPush masked"

# Journal: persistent (Bazzite) but bounded.
mkdir -p /usr/lib/systemd/journald.conf.d
cat > /usr/lib/systemd/journald.conf.d/50-rok.conf <<'EOF'
# ROK OS: keep logs for troubleshooting, but never more than 100 MB.
[Journal]
SystemMaxUse=100M
RuntimeMaxUse=50M
EOF

# Disk compression on btrfs (rok-btrfs-compress.service) and the first-login welcome (rok-welcome).
chmod 0755 /usr/libexec/rok/rok-btrfs-compress /usr/libexec/rok/rok-install-apps /usr/bin/rok-welcome
systemctl enable rok-btrfs-compress.service
# No browser comes with the system (owner 2026-12-16, replaces the Firefox preinstall of 2026-12-13):
# each user picks one in "Welcome to ROK OS" and only that one is installed (rok-install-apps).

# Restore points of user folders (phase 3): snapper config for /var/home created at first boot on
# btrfs (rok-snapshots-setup); timers do nothing until a config exists. Per user, game libraries and
# caches become their own subvolumes so they are not in the restore points (rok-home-subvols).
chmod 0755 /usr/libexec/rok/rok-snapshots-setup /usr/libexec/rok/rok-home-subvols /usr/bin/rok-versions
# Device Security: Secure Boot key + disk encryption (rok-security + root helper through pkexec, org.rokos.security).
chmod 0755 /usr/bin/rok-appearance /usr/libexec/rok/rok-look-apply /usr/bin/rok-security /usr/libexec/rok/rok-security-helper /usr/libexec/rok/rok-updates-allowed /usr/libexec/rok/rok-update-notify /usr/libexec/rok/rok-update-restart
# Ctrl+Alt+Del security screen (Lock, Switch user, Sign out, Change a password, Task Manager).
chmod 0755 /usr/bin/rok-security-screen /usr/bin/rok-formats /usr/bin/rok-install /usr/bin/rok-claude-code /usr/bin/rok-claude-open /usr/bin/rok-apps
chmod 0755 /usr/libexec/rok/rok-subid /usr/libexec/rok/rok-game-boost /usr/libexec/rok/rok-boxes-update
# Remote Desktop settings (KRdp, off by default): window, per-user worker, firewall helper, "connected" message.
chmod 0755 /usr/bin/rok-remote-desktop /usr/libexec/rok/rok-remote-desktop-user /usr/libexec/rok/rok-remote-desktop-helper /usr/libexec/rok/rok-remote-desktop-watch
systemctl --global enable rok-remote-desktop-watch.service   # runs only while the RDP server runs
systemctl enable rok-snapshots-setup.service snapper-timeline.timer snapper-cleanup.timer
systemctl --global enable rok-home-subvols.service
# "Restart to finish updating" message (like Windows), once per staged update.
systemctl --global enable rok-update-notify.path rok-update-notify.service
# Weekly updates for programs in the app boxes (Claude Desktop, .rpm/.deb/Arch installs); nothing if no box exists.
systemctl --global enable rok-boxes-update.timer
# ... and the restart itself at night when nobody uses the PC (Updates > "Restart at night"; on by default,
# owner 2026-12-15: "automated, as in Windows").
systemctl enable rok-update-restart.timer
# Signed updates only (PCs installed before the ROK OS key are switched once, in place).
chmod 0755 /usr/libexec/rok/rok-signed-updates
systemctl enable rok-signed-updates.service
