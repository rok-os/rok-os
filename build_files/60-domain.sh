#!/usr/bin/env bash
# Company domain (Active Directory) — "Work or school" app (rok-security --domain) joins the PC with
# realmd + adcli + SSSD, the standard Fedora way (also works with Samba AD). Nothing runs until the
# PC is joined: sssd starts only with /etc/sssd/sssd.conf, which `realm join` writes.
# realmd and samba-common-tools are already in Bazzite; this adds the AD client parts (~15 MB).
set -euo pipefail

dnf5 -y install sssd-ad adcli oddjob-mkhomedir krb5-workstation samba-gpupdate samba-client
# Make sure nothing is enabled before a join (realm join enables sssd + oddjobd itself).
systemctl disable sssd.service oddjobd.service >/dev/null 2>&1 || true
echo "60-domain: AD client installed (sssd-ad, adcli, oddjob-mkhomedir, krb5-workstation)"

# Group Policy: rok-gpupdate (timer below), ROK OS extension, gpupdate command,
# programs assigned by policy (user units, they do nothing outside a domain).
chmod 0755 /usr/libexec/rok/rok-gpupdate /usr/libexec/rok/rok-policy-apply /usr/libexec/rok/rok-gpo-programs /usr/libexec/rok/rok-gpo-network /usr/libexec/rok/rok-gpo-rdp /usr/bin/gpupdate
systemctl --global enable rok-gpo-programs.service rok-gpo-programs.path rok-gpo-network.service rok-gpo-network.path rok-gpo-rdp.service rok-gpo-rdp.path
# The refresh timer is on everywhere; the service runs only on a joined PC (keytab + smb.conf).
# So PCs joined before an update that added Group Policy get it too, with no new join.
systemctl enable rok-gpupdate.timer
echo "60-domain: Group Policy client (samba-gpupdate + ROK OS templates in /usr/share/rok/admx)"
