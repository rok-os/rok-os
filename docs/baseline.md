# Baseline — what Bazzite ships (measured before the ROK cleanup)

Measured 2026-12-12 on the Proxmox test VM 111 (4 vCPU Xeon E5-2609 v2, 8 GB RAM, std VGA, no GPU), image `rok-os:testing` built on Bazzite stable F45.20261207 with only branding + `25-desktop.sh` applied. User `tester` logged in to Plasma (Wayland), nothing opened, ~2 min after login.

## Numbers

| What | Value |
|---|---|
| RAM used at idle (`free -m`, "used") | **1573 MB** of 7923 MB |
| Boot | 2.9 s kernel + 2.7 s initrd + 21.9 s userspace = **27.5 s** to graphical.target |
| RPMs | 2650 |
| `/usr` | 11 GB |
| Journal on disk | 24 MB (persistent, no size limit set by Bazzite) |
| `/tmp` | tmpfs (Fedora default) |
| zram | 3.9 GB zstd, `vm.swappiness=60` |
| Network | `tcp_congestion_control=bbr`, `default_qdisc=fq_codel` |
| NTSYNC | `/dev/ntsync` present |

## Biggest processes at idle (RSS)

plasmashell 450 MB · kscreenlocker_greet 339 MB (screen had locked) · kwin_wayland 307 MB · **plasma-keyboard 259 MB** (on-screen keyboard, started in every session by Fedora's kde-settings kwinrc) · kded6 89 MB · cardwired 66 MB · **kdeconnectd 63 MB** · powerdevil 59 MB · xdg-desktop-portal 59 MB · ksecretd 56 MB · polkit agent 55 MB · **input-remapper 54 + 35 MB** · kaccess 54 MB · firewalld 53 MB · foreground-booster 52 MB · Xwayland 46 MB · tuned 43 MB · tuned-ppd 39 MB.

## Enabled system services

accounts-daemon, audit-rules, auditd, authselect-apply-changes, avahi-daemon, bazzite-flatpak-manager, bazzite-hardware-setup, bazzite-iwd-migration, bluetooth, bootc-update-ca-trust, bootc-update-crypto-policies, bootloader-update, **brew-setup**, cardwired, chronyd, dbus-broker, dmemcg-booster-system, ds-inhibit, fedora-atomic-desktop-mandb-update, fedora-kinoite-plasmalogin-workaround, fips-crypto-policy-overlay, firewalld, flatpak-add-fedora-repos, greenboot-healthcheck, greenboot-set-rollback-trigger, incus-workaround, **input-remapper**, intel_lpmd, kmsconvt@, lm_sensors, lvm-devices-import, lvm2-monitor, mcelog, mdmonitor, **ModemManager**, NetworkManager(+dispatcher, wait-online), ostree-remount, plasmalogin, qemu-guest-agent, rpmdb-rebuild, rtkit-daemon, selinux-autorelabel-mark, smartd, sshd (enabled by us on the test VM only), sssd, systemd-boot-clear-sysfail, systemd-confext, systemd-homed(+activate), systemd-network-generator, systemd-oomd, systemd-pstore, systemd-resolved, systemd-sysext, systemd-tpm2-clear, thermald, tuned, tuned-ppd, ublue-os-media-automount, udisks2, upower, uresourced, vboxservice, vgauthd, vmtoolsd.

Hypervisor agents (qemu-guest-agent, vboxservice, vmtoolsd, vgauthd) only start inside their hypervisor: no cost on real PCs. CUPS is already socket/path-activated (`cups.socket`, `cups.path`).

Timers: **rpm-ostree-countme** (Fedora usage counting), **dnf-makecache**, uupd (Universal Blue auto-update: image + Flatpaks, staged, applied on reboot), fstrim, logrotate, raid-check, systemd-tmpfiles-clean, unbound-anchor.

## Login autostarts (`/etc/xdg/autostart`)

at-spi, baloo_file (Bazzite excludes `$HOME`, so it indexes nothing), bazzite-announcement, **geoclue-demo-agent**, gmenudbusmenuproxy, **input-remapper-autoload**, kaccess, orca (only if the screen reader is on), DiskUtilityNotify, foreground-booster, **kdeconnect.daemon**, kunifiedpush-distributor, plasma fallback session restore, plasmashell, pam_kwallet_init, polkit agent, powerdevil, spice-vdagent / vboxclient / vmware-user (hypervisor only), xapp-sn-watcher, xdg-user-dirs, xembedsniproxy. Per user (from `/etc/skel`): Bazzite Portal, Steam.

## Gaming and Windows tooling already in Bazzite

steam 1.0.0.87 (RPM), lutris 0.5.23, umu-launcher 1.4.4 (`umu-run`), winetricks, protontricks, gamescope 3.17 (terra), MangoHud 0.8.4, vkcube, Vulkan loader 32/64-bit, Mesa Vulkan drivers, waydroid (no service enabled), input-remapper. **No** Wine RPM (Proton is downloaded on demand), **no** handler for `.exe`/`.msi` (double-click does nothing), **no** Heroic. Flatpaks: none in the image (Bazzite's ISO adds Firefox etc. at install time).

Lutris install scripts exist for: `ubisoft-connect`, `ea-app`, `gog-galaxy`, `battlenet` (lutris.net API 200). Heroic on Flathub: `com.heroicgameslauncher.hgl`, 324 MB.

## After the cleanup

See the "Phase 2 cleanup" entry in `DECISIONS.md` for what changed and the measured result.
