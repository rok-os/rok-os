#!/usr/bin/bash
# Turns the ROK OS image into the live installer environment (the ISO's squashfs).
# Based on Titanoboa's Bazzite example (github.com/ublue-os/titanoboa, examples/bazzite, Apache-2.0),
# without Bazzite's artwork, Flatpaks or game stores. Live only: installed PCs get PAYLOAD_REF.
#   TARGET_REF  — the image installed PCs follow for updates (bootc switch target)
#   PAYLOAD_REF — the image in the ISO's container storage that Anaconda installs (offline)
set -exo pipefail
: "${TARGET_REF:?}" "${PAYLOAD_REF:?}"

mkdir -p "$(realpath /root)" /var/lib/rpm-state
dnf5 -y versionlock clear || true

# 1. Fedora's own signed kernel for the live session, so the ISO boots with Secure Boot on any PC
#    before the Universal Blue key is enrolled. The installed system keeps Bazzite's kernel.
mapfile -t kpkgs < <(rpm -qa --qf '%{NAME}\n' 'kernel*' | grep -E '^kernel(-core|-modules(-core|-extra)?|-devel(-matched)?|-uki-virt)?$' | sort -u)
dnf5 -y --setopt=protect_running_kernel=False remove "${kpkgs[@]}"
rm -rf /usr/lib/modules/*
dnf5 -y --repo fedora,updates --setopt=tsflags=noscripts install kernel kernel-core kernel-modules kernel-modules-extra
kernel=$(find /usr/lib/modules -maxdepth 1 -mindepth 1 -type d -printf '%P\n' | head -1)
depmod "${kernel}"
dnf5 -y install nvidia-gpu-firmware || true

# 2. Live boot: initramfs that finds the squashfs on the ISO, and the "liveuser" session.
dnf5 -y install dracut-live livesys-scripts
DRACUT_NO_XATTR=1 dracut -v --force --zstd --reproducible --no-hostonly \
    --add "dmsquash-live dmsquash-live-autooverlay" \
    "/usr/lib/modules/${kernel}/initramfs.img" "${kernel}"
# Ventoy sticks: link the old dracut hooks path to the new one inside the initramfs
# (reason in the script and in docs/DECISIONS.md, 2026-12-28).
python3 /src/initrd-ventoy-link.py "/usr/lib/modules/${kernel}/initramfs.img"
sed -i 's/^livesys_session=.*/livesys_session=kde/' /etc/sysconfig/livesys
systemctl enable livesys.service livesys-late.service

# 3. Installer: Anaconda (Web UI, runs in a Firefox window inside the live session only;
#    nothing of it is installed on the PC). yad for the welcome dialog.
# fedora-multimedia (negativo17, disabled in the image like Bazzite does) provides mozilla-openh264, which
# Firefox needs because the image has negativo17's openh264 (seen 2026-12-17: without it dnf wanted to
# remove openh264 and the whole gdk-pixbuf chain).
dnf5 -y install --allowerasing --enablerepo=fedora-multimedia     anaconda-live libblockdev-btrfs libblockdev-lvm libblockdev-dm firefox yad rsync
mkdir -p /etc/anaconda/profile.d
cat >/etc/anaconda/profile.d/rok.conf <<'EOF'
# Anaconda profile for ROK OS (os-release ID stays "bazzite", see docs/DECISIONS.md)
[Profile]
profile_id = rok

[Profile Detection]
os_id = bazzite

[Network]
default_on_boot = FIRST_WIRED_WITH_LINK

[Bootloader]
efi_dir = fedora
menu_auto_hide = True

[Storage]
default_scheme = BTRFS
btrfs_compression = zstd:1
default_partitioning =
    /     (min 1 GiB, max 70 GiB)
    /home (min 500 MiB, free 50 GiB)
    /var  (btrfs)

[User Interface]
hidden_spokes =
    NetworkSpoke
    PasswordSpoke
# Owner 2026-12-28: fewer installer pages. The time zone is set in Welcome from the city the
# user picks. "Storage configuration" stays: it holds "Encrypt my data".
hidden_webui_pages =
    root-password
    network
    anaconda-screen-network
    anaconda-screen-date-time

[Localization]
# No geolocation: it would send the PC's IP address to a lookup service (no telemetry).
use_geolocation = False
EOF
. /usr/lib/os-release
echo "${NAME} ${VERSION_ID}" >/etc/system-release

# Installer text a user sees (owner 2026-12-28): no Fedora feedback QR code on the last page, and
# plain words instead of "Deployment starting: localhost/rok-os:testing" while the system is copied.
webui=/usr/share/cockpit/anaconda-webui
test -f "${webui}/index.css.gz"
{ gzip -dc "${webui}/index.css.gz"; printf '\n.feedback-section{display:none!important}\n'; } | gzip -9n >"${webui}/index.css.gz.new"
mv "${webui}/index.css.gz.new" "${webui}/index.css.gz"
rm -f "${webui}/index.css"   # cockpit serves the .gz; a stale plain copy would win
inst=$(ls /usr/lib64/python3*/site-packages/pyanaconda/modules/payloads/payload/rpm_ostree/installation.py)
rm -f "$(dirname "${inst}")"/__pycache__/installation.*.pyc
python3 - "${inst}" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
msg = 'Copying ROK OS to your disk. This takes 10 to 40 minutes, please wait…'
pairs = [
    ('_("Deployment starting: {}").format(ref)', f'"{msg}"'),
    ('_("Bootc deployment in progress: {}").format(ref)', f'"{msg}"'),
    ('_("Preparing deployment of {}").format(ref)', '"Preparing to copy ROK OS…"'),
    ('_("Deployment complete: {}").format(ref)', '"ROK OS is copied. Finishing…"'),
    ('_("Bootc deployment complete: {}").format(ref)', '"ROK OS is copied. Finishing…"'),
]
for old, new in pairs:
    if old not in s:
        sys.exit(f"installer text not found: {old}")
    s = s.replace(old, new)
open(p, "w").write(s)
PY
python3 -m py_compile "${inst}"

SB_KEY=/etc/pki/akmods/certs/akmods-ublue.der   # public key that signs Bazzite's kernel
test -f "${SB_KEY}"

mkdir -p /usr/share/anaconda/post-scripts
cat >>/usr/share/anaconda/interactive-defaults.ks <<EOF

%pre
mkdir -p /tmp/rok-install-logs
%end

# A BitLocker partition can break partitioning: say so before anything is changed.
%pre --log=/tmp/rok-install-logs/bitlocker.log
if lsblk -o FSTYPE --json | jq -e '.blockdevices | map(select(.fstype == "BitLocker")) | length > 0' >/dev/null; then
    run0 --user=liveuser yad --on-top --title="BitLocker drive found" --width=520 \\
        --text="<b>A drive encrypted with Windows BitLocker was found.</b>\n\nIt can stop the installation. If you install ROK OS next to Windows, turn BitLocker off in Windows first. If you install on another drive, you can go on." \\
        --button="Go on":0 --button="Cancel installation":10
    if [ \$? -eq 10 ]; then pkill liveinst; pkill firefox; exit 0; fi
fi
%end

%pre-install --erroronfail
rm -rf /mnt/sysroot/boot/efi/EFI/fedora
%end

# Bazzite's tools find the boot partition by this label.
%pre-install --erroronfail --log=/tmp/rok-install-logs/xboot.log
xboot_dev=\$(findmnt -o SOURCE --nofsroot --noheadings -f --target /mnt/sysroot/boot)
[ -n "\$xboot_dev" ] && e2label "\$xboot_dev" bazzite_xboot
%end

# The image's biggest layer (about 5 GB) does not fit in the live /var/tmp (half the RAM) on PCs
# with 8 GB or less: while installing, /var/tmp is a folder on the target disk.
%pre-install --erroronfail --log=/tmp/rok-install-logs/var-tmp.log
for d in /mnt/sysroot /mnt/sysimage; do
    if mountpoint -q "\$d"; then
        mkdir -p "\$d/.rok-install-tmp" && mount --bind "\$d/.rok-install-tmp" /var/tmp && echo "/var/tmp on \$d" && break
    fi
done
df -h /var/tmp
%end

%onerror
run0 --user=liveuser yad --timeout=0 --text-info --no-buttons --width=700 --height=450 \\
    --title="Installation failed" --text="The installation stopped. Please send a photo of this window to ROK IT." </tmp/anaconda.log
%end

# The date-and-time page is hidden: UTC until Welcome sets the user's city (and its time zone).
timezone Etc/UTC --utc

ostreecontainer --url=${PAYLOAD_REF} --transport=containers-storage --no-signature-verification
%include /usr/share/anaconda/post-scripts/rok-post.ks
EOF

cat >/usr/share/anaconda/post-scripts/rok-post.ks <<EOF
# Updates come from the online image, not from the copy on the ISO, and must carry the ROK OS signature.
%post --erroronfail --log=/tmp/rok-install-logs/bootc-switch.log
bootc switch --mutate-in-place --enforce-container-sigpolicy --transport registry ${TARGET_REF}
systemctl disable flatpak-add-fedora-repos.service || :
%end

# Secure Boot: queue the Universal Blue key; the PC asks to confirm it once (blue screen, password universalblue).
%post --nochroot --log=/tmp/rok-install-logs/secureboot.log
[ -d /sys/firmware/efi ] || exit 0
mokutil --sb-state 2>/dev/null | grep -q enabled || exit 0
mokutil --timeout -1 || :
printf 'universalblue\nuniversalblue\n' | mokutil --import ${SB_KEY} || :
if mokutil -t ${SB_KEY} 2>/dev/null | grep -q "already in the enrollment request"; then
    run0 --user=liveuser yad --on-top --timeout=0 --button=OK:0 --width=560 --title="One more step at the next start" \\
        --text="<b>Secure Boot: one blue screen at the next start</b>\n\n1. Press any key when the blue screen appears.\n2. Choose <b>Enroll MOK</b>, then <b>Continue</b>, then <b>Yes</b>.\n3. Type the password <b>universalblue</b> and press Enter (nothing shows while you type).\n4. Choose <b>Reboot</b>.\n\nThis lets your PC trust the ROK OS system. It is asked only once."
fi
%end

# Remove the temporary /var/tmp folder from the target disk.
%post --nochroot --log=/tmp/rok-install-logs/var-tmp-cleanup.log
umount /var/tmp 2>/dev/null || umount -l /var/tmp 2>/dev/null || :
for d in /mnt/sysroot /mnt/sysimage; do rm -rf "\$d/.rok-install-tmp"; done
%end
EOF

# 4. Image to install, copied into the ISO by tools/build-iso.sh (container storage in the squashfs).
#    The live /var/tmp is small (/run); ostree needs space while installing.
rm -rf /var/tmp; mkdir -p /var/tmp
cat >/etc/systemd/system/var-tmp.mount <<'EOF'
[Unit]
Description=Larger /var/tmp for the live installer

[Mount]
What=tmpfs
Where=/var/tmp
Type=tmpfs
Options=size=50%%,nr_inodes=1m

[Install]
WantedBy=local-fs.target
EOF
systemctl enable var-tmp.mount

# The image has /mnt -> var/mnt (ostree layout). Anaconda installs into /mnt/sysroot, and
# systemd-tmpfiles --root=/mnt/sysroot resolves the root to /var/mnt/sysroot, sees
# /mnt/sysroot/var/home as outside it and exits 73: the install fails. A real /mnt fixes it.
if [ -L /mnt ]; then rm /mnt; mkdir /mnt; fi

# 5. Live session tweaks: nothing runs that only makes sense on an installed PC.
for s in rok-gpupdate.timer rok-update-restart.timer rok-snapshots-setup.service rok-btrfs-compress.service \
         rok-android-init.service uupd.timer bootloader-update.service rpm-ostreed-automatic.timer \
         bazzite-hardware-setup.service ublue-system-setup.service check-sb-key.service \
         tailscaled.service brew-setup.service brew-update.timer brew-upgrade.timer; do
    systemctl disable "$s" 2>/dev/null || true
done
for s in ublue-user-setup.service ublue-flatpak-manager.service podman-auto-update.timer; do
    systemctl --global disable "$s" 2>/dev/null || true
done
rm -f /etc/xdg/autostart/rok-welcome.desktop /etc/skel/.config/autostart/steam*.desktop
mkdir -p /etc/skel/.config /etc/skel/.config/autostart /etc/skel/Desktop
printf '[Wallet]\nEnabled=false\n' >/etc/skel/.config/kwalletrc
# The screen must not lock while someone reads or installs.
printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' >/etc/skel/.config/kscreenlockerrc

cat >/usr/share/applications/rok-install.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Install ROK OS
Comment=Install ROK OS on this PC
Exec=liveinst
Icon=org.fedoraproject.AnacondaInstaller
Terminal=false
Categories=System;
EOF
cp /usr/share/applications/rok-install.desktop /etc/skel/Desktop/
chmod 0755 /etc/skel/Desktop/rok-install.desktop

cat >/usr/libexec/rok/rok-live-welcome <<'EOF'
#!/usr/bin/bash
# Live ISO only, started when the live desktop starts.
# Boot entry "Install ROK OS" (kernel option rok.install): the installer opens by itself.
# Boot entry "Try ROK OS": the welcome window lets the user choose.

secure_boot_check() {
    mokutil --sb-state 2>/dev/null | grep -qi 'SecureBoot enabled' || return 0
    yad --on-top --center --width=600 --title="ROK OS" --text-align=center --buttons-layout=center \
        --text="\n<span size='large'><b>Secure Boot is on</b></span>\n\nYou can install with it on. At the first start after installing, a blue screen asks you once to trust ROK OS: choose <b>Enroll MOK</b> and type the password <b>universalblue</b>. The installer shows these steps again at the end.\n\nNo extra step: restart, turn <b>Secure Boot</b> off in the BIOS setup (usually the Del or F2 key), and start from the USB stick again.\n" \
        --button="Restart":10 --button="Install now":0
    [ $? -eq 10 ] && { systemctl reboot; exit 0; }
    return 0
}

choose() {
    yad --on-top --center --no-escape --width=560 --title="ROK OS" --text-align=center --buttons-layout=center \
        --text="\n<span size='x-large'><b>Welcome to ROK OS</b></span>\n\nYou are running ROK OS from the USB stick. Nothing on this PC has been changed.\n\nTry it, or install it now. Games and app installs work only after installing.\n" \
        --button="Install ROK OS":10 --button="Try it first":0
    [ $? -eq 10 ]
}

if grep -qw rok.install /proc/cmdline; then
    sleep 3   # let the desktop finish starting
    secure_boot_check
    liveinst
    # Installer closed without restarting: offer it again.
    while choose; do secure_boot_check; liveinst; done
else
    if choose; then secure_boot_check; exec liveinst; fi
fi
exit 0
EOF
chmod 0755 /usr/libexec/rok/rok-live-welcome
# The installer (Anaconda Web UI in Firefox, window class "liveinst") opens maximized.
cat >/etc/skel/.config/kwinrulesrc <<'EOF'
[General]
count=1
rules=rok-installer

[rok-installer]
Description=ROK OS installer: full window
wmclass=liveinst
wmclassmatch=1
maximizehoriz=true
maximizehorizrule=3
maximizevert=true
maximizevertrule=3
EOF
cat >/etc/skel/.config/autostart/rok-live-welcome.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Welcome to ROK OS (live)
Exec=/usr/libexec/rok/rok-live-welcome
NoDisplay=true
EOF

# Test ISO only (tools/build-iso.sh --test puts rok-autoinstall.ks on the ISO and boots with
# rok.autoinstall): install without clicks for the automated VM test. Inert on the release ISO.
cat >/usr/libexec/rok/rok-live-autoinstall <<'EOF'
#!/usr/bin/bash
ks=/run/initramfs/live/rok-autoinstall.ks
[ -f "$ks" ] || exit 0
# Already installed (the VM booted the ISO again): stay in the live session.
lsblk -no LABEL | grep -qx bazzite_xboot && exit 0
anaconda --liveinst --cmdline --kickstart "$ks" && systemctl reboot
EOF
chmod 0755 /usr/libexec/rok/rok-live-autoinstall
cat >/etc/systemd/system/rok-live-autoinstall.service <<'EOF'
[Unit]
Description=TEST ISO ONLY: install ROK OS without clicks
ConditionKernelCommandLine=rok.autoinstall
ConditionPathExists=/run/initramfs/live/rok-autoinstall.ks
After=multi-user.target network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/libexec/rok/rok-live-autoinstall
StandardOutput=journal+console

[Install]
WantedBy=multi-user.target
EOF
systemctl enable rok-live-autoinstall.service

# Steam/Lutris do not work from a live session.
dnf5 -y remove steam lutris || true

# 6. Bootloader files where the ISO assembly expects them.
dnf5 -y install grub2-efi-x64-cdboot xorriso isomd5sum
mkdir -p /boot/efi
cp -a /usr/lib/efi/*/*/EFI /boot/efi/
cp -v /boot/efi/EFI/fedora/grubx64.efi /boot/efi/EFI/BOOT/fbx64.efi

rm -f /etc/localtime
systemd-firstboot --timezone UTC

mkdir -p /usr/lib/bootc-image-builder
cp /src/iso.yaml /usr/lib/bootc-image-builder/iso.yaml
dnf5 clean all
