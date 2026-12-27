#!/usr/bin/env bash
# Build the ROK OS image on the owner's PC, in WSL2 (FedoraLinux-45), as root (2026-12-15: faster
# than the Proxmox build VM 110). Run from PowerShell:
#   wsl -d FedoraLinux-45 -u root -- bash /mnt/c/path/to/rok-os/tools/pc-build.sh
# It copies the Windows working tree into /root/OS (Linux filesystem, much faster than /mnt/c),
# strips Windows line endings, commits to the local git history (never pushed anywhere), builds with
# `just build`, then pushes to the local test registry localhost:5000 (podman container "registry").
# Log: /root/build.log (BUILD_RC= / PUSH_RC= lines at the end).
set -uo pipefail

SRC=/mnt/c/path/to/rok-os
WORK=/root/OS
LOG=/root/build.log
MSG=${1:-"PC build $(date -Is)"}

exec > >(tee "${LOG}") 2>&1

for pkg in just git jq rsync; do
    command -v "${pkg}" >/dev/null || dnf -y -q install "${pkg}"
done
# zstd and libzstd must match, or podman cannot unpack image layers (seen 2026-12-15: zstd 1.6 with
# libzstd 1.5 -> "undefined symbol: ZSTD_isDeterministicBuild").
dnf -y -q upgrade zstd libzstd >/dev/null 2>&1 || true

# Local registry for the test VMs (starts with WSL).
mkdir -p /root/registry
if ! podman container exists registry; then
    # --network host: a real listening socket, so WSL forwards it to Windows localhost:5000.
    podman run -d --name registry --restart=always --network host -v /root/registry:/var/lib/registry docker.io/library/registry:2
fi
podman start registry >/dev/null 2>&1 || true

mkdir -p "${WORK}"
if [[ ! -d "${WORK}/.git" ]]; then
    # First run: take over the history from the old build VM (copied to the PC before Proxmox was stopped).
    if [[ -d /mnt/c/path/to/rok-os-backup/OS/.git ]]; then
        cp -a /mnt/c/path/to/rok-os-backup/OS/.git "${WORK}/"
    else
        git -C "${WORK}" init -q
    fi
fi
rsync -a --delete --exclude .git --exclude output --exclude docs/archive --exclude '__pycache__' "${SRC}/" "${WORK}/"
grep -rIl $'\r' "${WORK}" --exclude-dir=.git | xargs -r sed -i 's/\r$//'
# Files from the Windows drive (/mnt/c) all arrive as 0777. Give them normal modes, as a git checkout
# on Linux would: folders 0755, files 0644, scripts (#! first line) 0755. Without this the image had
# world-writable files in /etc (found 2026-12-16: any user could edit an autostart run by every user).
find "${WORK}" -path "${WORK}/.git" -prune -o -type d -exec chmod 0755 {} +
find "${WORK}" -path "${WORK}/.git" -prune -o -type f -exec chmod 0644 {} +
find "${WORK}" -path "${WORK}/.git" -prune -o -type f -print0 \
    | xargs -0 awk 'FNR == 1 { if ($0 ~ /^#!/) print FILENAME; nextfile }' \
    | while IFS= read -r f; do chmod 0755 "${f}"; done
cd "${WORK}"
git add -A
git -c user.name=rok -c user.email=rok@localhost commit -q -m "${MSG}" || true
echo "commit $(git log --oneline -1)"

start=$(date +%s)
just build rok-os testing ghcr.io/ublue-os/bazzite:stable
echo "BUILD_RC=$?"
podman tag localhost/rok-os:testing localhost:5000/rok-os:testing \
    && podman push -q --tls-verify=false localhost:5000/rok-os:testing
echo "PUSH_RC=$?"
echo "BUILD_MINUTES=$(( ($(date +%s) - start) / 60 ))"
# Keep the disk from filling up with old layers.
podman image prune -f >/dev/null 2>&1 || true
