#!/usr/bin/env bash
# Leave nothing from the build behind (bootc container lint checks /var and /tmp).
set -euo pipefail
dnf5 clean all
rm -rf /tmp/* 2>/dev/null || true
# dnf5 leaves state in /run and repo metadata (countme) in /var/lib/dnf (bootc lint: nonempty-run-tmp,
# var-tmpfiles). Neither belongs in an image: /run is runtime-only, /var is per-machine.
rm -rf /run/dnf /var/lib/dnf/repos

# Security: no file or folder that every user may change (CLAUDE.md priority 1). Sticky folders such
# as /tmp are fine. Found 2026-12-16 when a build from a Windows drive copied everything as 0777.
ww=$(find /usr /etc -xdev \( -type f -o -type d \) -perm -0002 ! -perm -1000 2>/dev/null | head -20)
if [[ -n "${ww}" ]]; then
    echo "99-cleanup: world-writable files in the image:" >&2
    echo "${ww}" >&2
    exit 1
fi
echo "99-cleanup: no world-writable files"

# No personal login data may ever ship (owner 2026-12-19): store sign-ins (GOG, Epic, Steam) and test
# accounts exist only on the PCs where people signed in. Fail the build if any such file is in the image.
leaks=$(find /etc /usr/share/rok /usr/libexec/rok /var/home /root /opt -xdev \
          \( -path '*/rok/gog/auth.json' -o -path '*/rok/epic/user.json' -o -name 'loginusers.vdf' \
             -o -path '*heroic*/config/heroic/*.json' -o -path '*legendary/user.json' \) -print 2>/dev/null || true)
if [[ -n "${leaks}" ]] || grep -rIlqE '"refresh_token"[[:space:]]*:[[:space:]]*"[A-Za-z0-9]' /etc /usr/share/rok /var/home /root 2>/dev/null; then
    echo "99-cleanup: login data found in the image, refusing to build:" >&2
    echo "${leaks}" >&2
    exit 1
fi
echo "99-cleanup: no login data in the image"
