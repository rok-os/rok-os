#!/bin/bash
# TEST ONLY (runs on the build VM): build rok-os:testing, install it to a raw disk as a generic UEFI
# image, add a "tester" user (created on first boot) + sshd with the build key, convert to VHDX for
# the local Hyper-V test VM (tools/hyperv-test-vm.ps1). Never used for user images.
# Usage: bash tools/make-test-vhdx.sh /path/to/ssh-key.pub   → /var/tmp/rokvm/rok-os.vhdx
set -euo pipefail
KEY=${1:?ssh public key}
cd ~/OS
just build rok-os testing ghcr.io/ublue-os/bazzite:stable > /tmp/build.log 2>&1 || { tail -20 /tmp/build.log; exit 1; }
podman tag localhost/rok-os:testing localhost:5000/rok-os:testing
podman push -q --tls-verify=false localhost:5000/rok-os:testing
OUT=/var/tmp/rokvm
sudo rm -rf "${OUT}"; sudo mkdir -p "${OUT}"; sudo cp "${KEY}" "${OUT}/key.pub"
sudo truncate -s 64G "${OUT}/rok.raw"
podman save localhost/rok-os:testing | sudo podman load -q
sudo podman run --rm --privileged --pid=host -v /dev:/dev -v /var/lib/containers:/var/lib/containers \
    -v "${OUT}:/output" --security-opt label=type:unconfined_t localhost/rok-os:testing \
    bootc install to-disk --via-loopback --generic-image --wipe \
    --root-ssh-authorized-keys /output/key.pub /output/rok.raw
LOOP=$(sudo losetup -fP --show "${OUT}/rok.raw")
lsblk -o NAME,SIZE,FSTYPE "${LOOP}"
# bootc's layout: p1 BIOS boot, p2 ESP, p3 root (lsblk shows no FSTYPE for fresh loop partitions).
ROOTP="${LOOP}p3"
sudo mkdir -p /mnt/rokvm
sudo mount "${ROOTP}" /mnt/rokvm
for D in /mnt/rokvm/ostree/deploy/*/deploy/*/; do
    [[ -d "${D}etc" ]] || continue
    E="${D}etc/systemd/system"
    sudo mkdir -p "${E}/multi-user.target.wants"
    sudo ln -sf /usr/lib/systemd/system/sshd.service "${E}/multi-user.target.wants/sshd.service"
    # The ROK firewall zone has no ssh: open it on this test disk only (before firewalld starts;
    # done in the VM so SELinux labels are right).
    sudo tee "${E}/rok-test-ssh.service" >/dev/null <<'UNIT'
[Unit]
Description=TEST ONLY: allow SSH through the ROK firewall zone
Before=firewalld.service
ConditionPathExists=!/var/lib/rok-test-ssh.done
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'firewall-offline-cmd --zone=rok --add-service=ssh && touch /var/lib/rok-test-ssh.done'
[Install]
WantedBy=multi-user.target
UNIT
    sudo ln -sf ../rok-test-ssh.service "${E}/multi-user.target.wants/rok-test-ssh.service"
    # bootc install to-disk writes no /etc/fstab → gpt-auto automounts the ESP on /boot and updates fail.
    sudo ln -sf /dev/null "${E}/boot.automount"
    sudo tee "${E}/rok-test-user.service" >/dev/null <<'UNIT'
[Unit]
Description=TEST ONLY: create the tester user
ConditionPathExists=!/var/lib/rok-test-user.done
Before=plasmalogin.service
[Service]
Type=oneshot
ExecStart=/bin/sh -c 'useradd -m -G wheel -c Tester tester && echo tester:tester | chpasswd; touch /var/lib/rok-test-user.done'
[Install]
WantedBy=multi-user.target
UNIT
    sudo ln -sf ../rok-test-user.service "${E}/multi-user.target.wants/rok-test-user.service"
    echo "patched ${D}"
done
sudo umount /mnt/rokvm
sudo losetup -d "${LOOP}"
sudo qemu-img convert -O vhdx -o subformat=dynamic "${OUT}/rok.raw" "${OUT}/rok-os.vhdx"
sudo rm -f "${OUT}/rok.raw"
sudo chmod 644 "${OUT}/rok-os.vhdx"
ls -la "${OUT}"
