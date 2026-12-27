#!/usr/bin/env bash
# ClamAV (Fedora packages, ~20 MB of programs). Off until the user picks a mode in Device Security
# (or Welcome): the virus database (~110 MB) is downloaded on the user's PC only then, never baked in.
#   On demand (recommended): rok-clamd.socket starts clamd at the first scan, rok-clamd-idle.timer
#     stops it after 15 idle minutes (clamd holds the database in ~1 GB RAM while it runs). Scanned:
#     new files in Downloads (user path unit) and each new Windows program before its first run (rok-run).
#   Always on: clamd stays running + clamonacc checks files in /var/home when they are opened.
# Mode switch: /usr/libexec/rok/rok-security-helper antivirus off|ondemand|realtime.
set -euo pipefail

dnf5 -y install clamav clamav-freshclam clamd

CONF=/etc/clamd.d/scan.conf
# Fedora's scan.conf is all comments except LogSyslog + User clamscan.
cat >> "${CONF}" <<'EOF'

# --- ROK OS ---
# Socket shared with rok-clamd.socket (systemd socket activation).
LocalSocket /run/clamd.scan/clamd.sock
FixStaleSocket yes
# Clients pass open files (clamdscan --fdpass), so clamd never needs access to users' folders.
# "Always on" mode: clamonacc checks files in the user folders when they are opened (fanotify on the
# whole mount; per-folder watching (OnAccessIncludePath) fails on large homes). rok-security-helper
# switches this to /var when /var/home is not its own mount.
OnAccessMountPath /var/home
OnAccessExcludeUname clamscan
OnAccessExcludeRootUID yes
# (No OnAccessExtraScanning: its inotify watches fail on large homes; files are checked when opened.)
EOF
clamconf -c "${CONF}" >/dev/null 2>&1 || true

# Nothing runs until a mode is chosen.
for u in clamd@scan.service clamav-freshclam.service clamav-freshclam-once.timer clamav-clamonacc.service clamonacc.service; do
    systemctl disable "${u}" >/dev/null 2>&1 || true
done
chmod 0755 /usr/libexec/rok/rok-av-scan /usr/libexec/rok/rok-clamd-idle
# Per-user watchers start only while /etc/rok/antivirus-on exists (ConditionPathExists).
systemctl --global enable rok-av-downloads.path rok-av-onaccess.path
# Boot check: saved mode on but scanner socket disabled → re-apply the mode (rok-av-ensure.service).
systemctl enable rok-av-ensure.service
echo "55-antivirus: ClamAV $(rpm -q --qf '%{VERSION}' clamav) installed, off until the user chooses a mode"
