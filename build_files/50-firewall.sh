#!/usr/bin/env bash
# Firewall: nothing inbound by default (CLAUDE.md priority 1, PLAN phase 3).
# Bazzite keeps Fedora Workstation's zone, which opens TCP/UDP 1025-65535 to the network.
# Our zones/policy are in /usr/lib/firewalld (overlay); here we make "rok" the default and
# check that firewalld accepts the whole configuration. Recorded in docs/DECISIONS.md.
set -euo pipefail

CONF=/etc/firewalld/firewalld-workstation.conf
[[ -f "${CONF}" ]] || { echo "50-firewall: ${CONF} missing" >&2; exit 1; }
sed -i 's/^DefaultZone=.*/DefaultZone=rok/' "${CONF}"
grep -qx 'DefaultZone=rok' "${CONF}"

firewall-offline-cmd --check-config
[[ "$(firewall-offline-cmd --get-default-zone)" == rok ]]
echo "50-firewall: default zone $(firewall-offline-cmd --get-default-zone): $(firewall-offline-cmd --zone=rok --list-services)"

# SSH server: Bazzite's preset already disables it; make sure nothing re-enabled it.
systemctl disable sshd.service sshd.socket >/dev/null 2>&1 || true
