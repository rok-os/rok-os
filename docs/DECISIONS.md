# ROK OS — decision log

Newest last. Every change to a Bazzite default records the old value, the new value and why (CLAUDE.md, "How to work" 2).

## 2026-12-12 — Product goals (owner)

English only, superb graphics, user friendly. Written into CLAUDE.md as non-negotiable rules; `docs/DESIGN.md` is the visual reference.

## 2026-12-12 — English only: what that means

- **Removed:** UI translations (`/usr/share/locale/*/LC_MESSAGES` and `LC_SCRIPTS` except English, Qt `.qm` files, translated man pages) in `build_files/30-english.sh`; `%_install_langs en_US:en` for packages layered later; `LANG=en_US.UTF-8`; the installer's language page is pre-set by kickstart.
- **Kept:** keyboard layouts (Romanian etc.), glibc locales (regional formats — dates, numbers, currency in Romanian style with an English UI), spell-check dictionaries. These are not UI languages and users need them.
- Disk saved is printed by the build step; record the number here after the first CI build.

## 2026-12-12 — Base image and repo layout

- Repo started from `ublue-os/image-template` (Apache-2.0, copy of its licence in `LICENSE.image-template`). Our code is GPL-3.0 (`LICENSE`).
- `Containerfile` takes `BASE_IMAGE`: `ghcr.io/ublue-os/bazzite:stable` → `rok-os`, `ghcr.io/ublue-os/bazzite-nvidia:stable` → `rok-os-nvidia` (CI matrix).
- Build steps are numbered scripts in `build_files/` run by `build.sh` in order: packages → overlay → branding → English → initramfs → cleanup. The overlay runs after packages so our configs win.

## 2026-12-12 — Tags

Every `main` build is pushed as `:testing` (+ date and SHA tags). `:latest` will be promoted from `:testing` only after the `docs/TESTING.md` checklist passes on real PCs. Until then the ISO installs `:testing`.

## 2026-12-12 — os-release: change what users see, keep ID

| Key | Bazzite | ROK OS |
|---|---|---|
| NAME, PRETTY_NAME | Bazzite | ROK OS |
| LOGO | bazzite-logo | rok-logo |
| HOME/SUPPORT/BUG/DOC URLs | bazzite.gg, discord, GitHub | rokit.ro (placeholder until the site exists) |
| DEFAULT_HOSTNAME | bazzite | rok-os |
| VARIANT_ID, IMAGE_ID | bazzite… | rok-os / rok-os-nvidia |
| ID, ID_LIKE, VERSION_ID, CPE_NAME | bazzite, fedora | **unchanged** |

Why keep ID: Bazzite's `ujust` recipes, update tooling and bootloader paths read `ID`; changing it risks breaking updates for no visible gain. `image-info.json` gets our image ref so Bazzite's update/rebase helpers follow our image, not theirs.

## 2026-12-12 — Desktop look (overrides of Bazzite files)

| Bazzite file / value | ROK OS |
|---|---|
| `/etc/xdg/kdeglobals` (steamdeck-kde-presets-desktop): LookAndFeel `com.valve.vapor.desktop`, Noto Sans, Konsole "Vapor" | LookAndFeel `org.rokos.desktop`, ColorScheme ROKDark, Inter 10, breeze-dark icons, Konsole "ROK"; `kcm_updates=false` kept |
| `/etc/xdg/kscreenlockerrc`: convergence.jxl | ROK dark wallpaper |
| `/etc/xdg/plasmarc`: AdaptiveTransparency | kept + default wallpaper package ROK |
| `/usr/lib/plasmalogin/defaults.conf`: `/usr/share/backgrounds/default.jxl` | ROK dark wallpaper |
| `/etc/xdg/kcm-about-distrorc`: Bazzite logo/name | ROK OS |
| `.../updates/bazzite-pins.js`: browser, Steam, Lutris, Konsole, Bazaar, Bazzite portal, files | browser, files, Bazaar (app store), System Settings — Steam/Lutris come with the Games pack |
| `kicker-extra-favoritesrc`: same set as pins | browser, Dolphin, Bazaar, Settings, Konsole |
| `/etc/xdg/gtk-3.0/settings.ini` | Breeze, Inter 10, breeze-dark icons, dark preferred |
| Plymouth spinner `watermark.png` (Bazzite logo), background black | ROK mono mark + wordmark, background `#121118`; initramfs rebuilt with Bazzite's dracut flags |

Dark is the default because it is the better first impression for gamers and video; light is one click away (and the welcome app will ask).

## 2026-12-12 — Fonts added

`rsms-inter-fonts` (UI), `google-carlito-fonts`, `google-crosextra-caladea-fonts` (Office layout). All from Fedora repos, open licences (OFL / Apache-2.0). The google/fonts build of Caladea is ~4.5% narrower than Cambria (measured in Rokit Docs) — Fedora's crosextra package is the correct original.

## 2026-12-12 — Plan corrections after review

- Power profiles: Fedora uses `tuned` + `tuned-ppd`, not power-profiles-daemon → profiles built on tuned.
- Discord on Wayland with screen-share audio → Vesktop in the Games pack.
- "Previous versions" in Dolphin has no ready KDE component → own small plugin, may slip to 1.1.
- Verify before tuning: `/tmp` tmpfs, zram, BBR, NTSYNC may already be Bazzite/Fedora defaults.
- Bubblewrap around `umu-run` may conflict with pressure-vessel → test in week 2.

## 2026-12-12 — Licences of what we depend on

| Component | Licence | How used |
|---|---|---|
| ublue-os/image-template | Apache-2.0 | repo skeleton, Justfile, workflows (modified) |
| Bazzite | Apache-2.0 (repo); RPMs under their own licences | base image, not vendored |
| Inter | OFL-1.1 | Fedora package |
| Carlito | OFL-1.1 | Fedora package |
| Caladea | Apache-2.0 | Fedora package |
| KDE Breeze | LGPL/GPL | in base image |

## 2026-12-12 — No GitHub yet; handoff (owner)

Owner: nothing goes to GitHub for now. The repo stays local (no commits). Builds happen on a local Fedora VM with podman (`HANDOFF.md` §3) until the account exists; the workflows stay ready. `HANDOFF.md` lets another Claude Code account continue.

## 2026-12-12 — Rokit Suite built into ROK OS (owner)

Rokit Mail, Docs and Sheets (the company's own Outlook/Word/Excel replacement, Tauri + Rust) ship in the base image as the default mail, calendar and office apps, replacing the LibreOffice/OnlyOffice idea for the Office pack. Why it fits the clean-image rule: no background service when closed, offline, no server dependency, same ROK IT visual identity. Still removable from "Installed by ROK". Prerequisite: a Linux `.rpm` build of Rokit with Linux locale detection and the self-updater disabled when installed by the OS.

## 2026-12-12 — Local build VM on Proxmox; test disk via bootc-image-builder

Builds run on Proxmox VM 110 `rok-os-build` (Fedora 43 Cloud, podman 5.6, just; 6 cores, 12 GB RAM, 120 GB on `local-zfs`, DHCP 192.0.2.10, user `rok`, SSH key `~/.ssh/id_ed25519_build` on the owner's PC). The repo is copied with `tar | ssh` (no git remote). Instead of installing Bazzite and rebasing, the test VM boots a qcow2 made by bootc-image-builder straight from `localhost/rok-os:testing`, with a throwaway user from `disk_config/disk-test.toml` (never used for user-facing images).

First build findings (base: Bazzite stable F45.20261207, kernel 7.3.6-ogc4.1):
- Fedora 45 Bazzite has **no Qt5** (`/usr/share/qt5/translations` missing). `30-english.sh` failed under `set -e`/`pipefail` (`du` on the missing path, and a loop ending in `[[ -d ]] && …`). Fixed: only existing dirs are measured, `if` instead of `&&`. Translations 705 MB → 73 MB.
- `rsms-inter-fonts`, `google-carlito-fonts`, `google-crosextra-caladea-fonts` exist in F45 — package names confirmed.
- `/usr/lib/plasmalogin/defaults.conf` is still owned by `kde-settings-plasmalogin`; `bazzite-pins.js` and `kicker-extra-favoritesrc` paths are still valid, our versions replace them.
- dracut prints `FAILED: dracut-install ... /root` inside the container; non-fatal, the initramfs is written and contains our Plymouth watermark (checksum matches).
- `bootc container lint`: 13 passed, 1 warning (`/run/dnf` left by dnf5) → removed in `99-cleanup.sh`.
- bootc-image-builder needs x86-64-v3; the Proxmox Xeon E5-2609 v2 is v2 → the test disk is made with `bootc install to-disk` from our image onto a second disk of the build VM instead.

## 2026-12-12 — First boot findings → `25-desktop.sh`

Test VM 111 `rok-os-test` (SeaBIOS, 4 cores, 8 GB, std VGA; disk from `bootc install to-disk`). Boot splash with the ROK mark, GRUB entries "ROK OS", login screen with the ROK wallpaper and Inter: OK. `rok-selftest`: SELinux enforcing, firewall on, NTSYNC, zram, theme org.rokos.desktop.

Bazzite defaults we override (current → new, why):
- **Taskbar pins** live in Plasma's panel template `/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js` (Bazzite's plasma-desktop build): browser, Steam, Lutris, Konsole, Bazaar, Bazzite Portal, file manager → browser, file manager, Bazaar, System Settings (clean desktop; Steam/Lutris come with the Games pack). Patched at build time by regex; the build fails if the pattern disappears upstream. Start button icon → `rok-logo`.
- **Colours**: `/etc/xdg/kdeglobals` had only `ColorScheme=ROKDark` → accent stayed Breeze blue. Plasma needs the `[Colors:*]`, `[ColorEffects:*]` and `[WM]` groups; merged from `ROKDark.colors` at build time.
- **First-login autostarts**: `/etc/skel/.config/autostart/bazzite-portal.desktop` and `steam.desktop` removed (our welcome app replaces the portal; Steam via Games pack). `/etc/xdg/autostart/bazzite-announcement.desktop` → `Hidden=true` (Bazzite news would confuse ROK OS users).

Test-setup artifacts, not image bugs: `bootloader-update.service` fails under SeaBIOS (no EFI dir); `ublue-os-media-automount.service` fails because `bootc install to-disk` writes no `/etc/fstab` (the installer does). The test VM got sshd enabled by hand on its disk, a `tester` user and autologin via `/etc/plasmalogin.conf.d/zz-test-autologin.conf` — test VM only.

`rok-selftest`: "Disk /" reported the composefs root (always 100%) → now reports `/var`.

Verified after the `25-desktop.sh` build (test VM updated with `bootc switch 192.0.2.10:5000/rok-os:testing` from a local registry on the build VM, only the changed 326 MB layer pulled): fresh user gets the ROK Start icon, pins Firefox / Files / Bazaar / System Settings, no Portal/Steam/announcement windows, ROK Dark with purple accent in Qt apps (`docs/screenshots/`). Notes:
- Flatpaks (Firefox etc.) come from Bazzite's **ISO**, not the image; `bazzite-flatpak-manager` only configures. A disk made with `bootc install` has no browser, and Plasma silently drops the `preferred://browser` pin. → our ISO config must embed Firefox (phase 7).
- Updating a `bootc install to-disk` system without `/etc/fstab`: systemd-gpt-auto mounts the ESP on `/boot` (autofs) and `ostree-finalize-staged` fails with "Remounting /boot read-write: Invalid argument" — the update silently does not apply. Test VM workaround: `systemctl mask boot.automount`. Installer-made systems have fstab; check this again when we test the ISO.
- To screenshot a Qt app launched over SSH, copy the full environment of the user's `plasmashell` (else no KDE platform theme → light Breeze, misleading).

## 2026-12-12 — Phase 2 cleanup (`35-services.sh`, `/etc/xdg/kwinrc`) — measured

Bazzite/Fedora default → ROK default (reason). Full baseline in `docs/baseline.md`.
- `rpm-ostree-countme.timer` enabled → disabled (Fedora usage counting; "no telemetry" rule).
- `dnf-makecache.timer` enabled → disabled (useless on an image-based system).
- `ModemManager.service` enabled → disabled (4G/5G modems only; users who need it: `systemctl enable --now ModemManager`, later a switch in Settings).
- `input-remapper.service` + autoload autostart → off (optional extra).
- `brew-setup.service` enabled → disabled (unpacked 222 MB of Homebrew into /home on first boot; developer tool). The 165 MB tarball stays in the image for `ujust` recipes that need brew.
- Autostarts hidden: `geoclue-demo-agent` (privacy), `org.kde.kdeconnect.daemon` (~60 MB). Note: kdeconnectd is still started by the KDE Connect system-tray plasmoid via D-Bus → next step: remove that plasmoid from the default tray or move KDE Connect to the Office pack.
- On-screen keyboard: Fedora's kde-settings `kwinrc` sets `InputMethod=org.kde.plasma.keyboard` + `VirtualKeyboardEnabled=true`, so `plasma-keyboard` (259 MB) ran in every session → off in `/etc/xdg/kwinrc` (higher priority in `XDG_CONFIG_DIRS`); users enable it in Settings > Keyboard > Virtual Keyboard.
- journald: persistent (Bazzite) → plus `SystemMaxUse=100M`, `RuntimeMaxUse=50M`.
- Units are disabled at build time and listed in `/usr/lib/systemd/system-preset/10-rok.preset` so a preset run keeps them off.
- Kept on purpose: Steam and Lutris RPMs (owner wants Steam/Epic/GOG/Ubisoft/EA to work out of the box; they cost nothing when not running and Bazzite's gaming integration expects them — the plan's "remove Steam" item is dropped), CUPS (already socket-activated), avahi (printer discovery), smartd (disk health), hypervisor agents (only start inside their hypervisor), uupd (staged auto-updates, applied on reboot), baloo (Bazzite excludes `$HOME`, so it indexes nothing).

Result on the test VM, fresh user, idle 2–3 min after login: **RAM used 1573 → 1200 MB (−373 MB, −24 %)**, boot 27.5 → 26.4 s.

## 2026-12-12 — Windows programs and game stores (`40-windows.sh`, `rok-run`, `rok-games`)

- `rok-run` (our glue, GPL-3.0): default handler for .exe/.msi/.lnk/.bat (`/etc/xdg/mimeapps.list`). Runs through Bazzite's `umu-run` (umu-launcher, GPL-3.0) with one shared prefix `~/.local/share/rok/windows`, `PROTONPATH=GE-Proton` (downloaded by umu on first use, ~700 MB with the runtime; nothing Microsoft in the image). After the program exits, new Windows Start-menu/desktop shortcuts become Start-menu entries (`~/.local/share/applications/rok-windows/`, icon extracted with icoutils), and entries whose shortcut disappeared are removed. Isolation (bubblewrap) and ClamAV scan-before-first-run are phase 3.
- `rok-games` ("Game Stores" in the Start menu, category Games): checklist for Heroic (Flathub `com.heroicgameslauncher.hgl`, per user: Epic, GOG, Amazon), Ubisoft Connect, EA app, GOG Galaxy, Battle.net (Lutris install scripts `ubisoft-connect`, `ea-app`, `gog-galaxy`, `battlenet`, which download the official installers on the user's PC), and opens Steam. Heroic: GPL-3.0; Lutris: GPL-3.0.
- `rok-selftest` reports the .exe handler and installed game stores.
- Verified end to end on the test VM (owner approved): 7-Zip 64-bit installer via `rok-run` (`/S`). First run: umu downloaded steamrt4 (~830 MB) and GE-Proton11-18 (~1.6 GB unpacked), created the prefix, NTSYNC active, installer exit 0; the "7-Zip File Manager" Start-menu entry appeared and launches 7zFM.exe (`docs/screenshots/2026-12-12-7zip-running.png`).
- Fix: the icon lookup now reads the target `C:\...\x.exe` that the .lnk stores as plain text (shortcut names rarely match the .exe name), maps it through `dosdevices`, and picks the biggest square image, first icon group on ties (7zFM's largest .ico was a 110×63 toolbar strip).
- Note: desktop IDs in the `rok-windows/` subfolder are `rok-windows-rok-win-<id>.desktop` (matters for `gtk-launch`).
- Wine windows were classic grey (GE-Proton prefixes default to Wine's "Light" msstyles theme). `rok-run` now creates a new Windows folder by first importing `/usr/share/rok/wine/rok-dark.reg`: ROK Dark system colours (`HKCU\Control Panel\Colors`, from DESIGN.md) and the visual theme off (`ThemeManager` `ThemeActive=0`), otherwise headers and status bars stay light. Verified on 7-Zip (`docs/screenshots/2026-12-12-7zip-rok-dark.png`). Games and apps that draw their own UI are unaffected.

## 2026-12-12 — Local Hyper-V test VM (UEFI + Secure Boot)

- Disk: `tools/make-test-vhdx.sh` on the build VM (`bootc install to-disk --via-loopback --generic-image`, ~75 min on the Proxmox disk at ~3 MB/s), VHDX copied to `D:\ROK-VM\` (14 GB). VM: `tools/hyperv-test-vm.ps1` (Gen 2, Secure Boot "Microsoft UEFI CA", vTPM, 6 vCPU, 8 GB, Default Switch). Creating/inspecting Hyper-V VMs needs elevation: Claude's shell is not elevated, so each step is one UAC click by the owner. The WMI thumbnail API (`GetVirtualSystemThumbnailImage`) hung on this Windows build; pictures come from `tools/screen-shot.ps1`, which copies only the console window's area while it is in front.
- Result: **UEFI + Secure Boot works up to GRUB** — the signed shim/GRUB from the generic image load and show "ROK OS (ostree:0)" (`docs/screenshots/2026-12-12-hyperv-uefi-grub.png`). The earlier OVMF "No bootable option" was the missing `--generic-image` (fallback `EFI/BOOT/BOOTX64.EFI`).
- Problem: GRUB stays on the menu with no countdown although `timeout=1` (same bootupd static config auto-boots on the SeaBIOS VM). Likely a GRUB timer issue on Hyper-V Gen 2; must be checked on a real UEFI PC before release (a user stuck at GRUB is a blocker). Possible fix if it also happens on hardware: `GRUB_TIMEOUT_STYLE=hidden` / `menu_auto_hide` like Fedora Workstation.
- **Secure Boot finding:** with Secure Boot on, choosing the entry returned to the GRUB menu: Bazzite's kernel is signed with the Universal Blue key, which a PC trusts only after the MOK is enrolled (Bazzite's installer does it: blue MokManager screen on first reboot, password `universalblue`). `bootc install to-disk` does not, so the test VM now runs with Secure Boot off. Before release: the ISO must enroll the key and Alex must see the MokManager step on a real PC; our installer/welcome text must explain it in plain English (or we document `ujust enroll-secure-boot-key`). Also recheck whether GRUB's missing countdown was only this failed first attempt.
- Secure Boot off: boots to the login screen (`docs/screenshots/`), tester user created, RAM 743 MB at the greeter. First boot 66 s: `cardwired.service` 33 s (Bazzite's GPU/display helper, waits in a VM with no GPU) and 26 s for the root partition to appear (first boot). Recheck on second boot and on hardware.

## 2026-12-13 — Task Manager, Android apps built in, clean Start menu

- **Task Manager (owner: must have):** Bazzite already ships KDE's System Monitor (`plasma-systemmonitor`, GPL). `25-desktop.sh` renames its menu entry to "Task Manager" (keywords task manager/taskmgr/end task), adds the Windows shortcut **Ctrl+Shift+Esc** next to KDE's Meta+Esc (`X-KDE-Shortcuts`), and `/etc/xdg/systemmonitorrc` opens it on the Applications page (default was Overview) — closest to Task Manager's process list.
- **Android apps (.apk), built in (owner: "the user installs nothing"):** Waydroid 1.6 is in Bazzite (GPL-3.0). `45-android.sh` adds the Android images to `/usr/share/waydroid-extra/images` (LineageOS 20 VANILLA system 2026-09-27 + MAINLINE vendor 2026-10-22, pinned by sha256 from Waydroid's OTA list; no Google apps, so nothing Google-licensed is redistributed; LineageOS is Apache-2.0/GPL with public sources). `rok-android-init.service` runs `waydroid init` from those images on first boot (no download). The container is **off** until an Android app is opened; `50-rok-android.rules` lets the active local user start `waydroid-container.service` without a password (start only). Double-click `.apk` → `rok-apk` (mime default) → starts Android, `waydroid app install`, apps appear in Start and open as separate windows (`persist.waydroid.multi_windows`). Cost: image +~1 GB on disk, 0 RAM until used. Limits (told in rok-apk --help): no Google Play services → most banking apps and Play-Integrity apps won't run; NVIDIA uses Bazzite's waydroid-nvidia path in the helper.
- **Clean Start menu (owner: no programs we don't need):** of 42 visible entries, 22 hidden (`NoDisplay=true`, list with reasons in `25-desktop.sh` §5): Bazzite Portal/Updater/Documentation/Discourse, Bold Brew, developer tools (KDebugSettings, Journald Browser, Kate), duplicates (KDE System Settings, KDE Connect Indicator/SMS, KFind), KWalletManager, KRDC/Krfb (desktop sharing: not one click away), Firewall, Btrfs Assistant, Input Remapper, ROM Properties, Help Center, Menu Editor, Force Restart Waydroid. Also hidden: the Waydroid full-Android-screen entry (owner: the OS runs .apk apps, it does not become Android). Renamed: KWrite → Text Editor, Spectacle → Screenshot, Konsole → Terminal. Packages stay installed (removing RPMs from Bazzite risks breaking its dependencies and tools; closed apps cost nothing); the RPM-level review is a separate step with measured disk savings.

## 2026-12-13 — Android apps verified, weather on the taskbar, welcome screen with gaming profile, memory/disk tuning

- **.apk verified end to end** on the Hyper-V VM: F-Droid.apk installed by `rok-apk` with no password (polkit rule works from the user's session), appears in Start, opens as its own window in ROK dark (`docs/screenshots/2026-12-13-apk-fdroid-window.png`). Android cold start 14 s, +~900 MB RAM while Android apps are open. Waydroid already hides its 12 LineageOS system apps (Clock, Contacts...) from the menu. Fixes found by the test:
  - `rok-apk` waited on `waydroid shell` (needs root) → waits on `waydroid app list` instead, and checks the app list grew after `app install` (it returns 0 even when Android refuses an app).
  - The Android session is started as its own user unit (`systemd-run --user`), so it survives the installer process; a stale session (container stopped) is stopped first.
  - Multi-window mode must be in `waydroid.cfg` `[properties]` before the first session (`waydroid prop set` only applies from the next one): `rok-android-setup` writes `persist.waydroid.multi_windows = true` and runs `waydroid upgrade --offline`. Without it the first app opened in Android's full screen mode (invisible, container frozen).
- **Task Manager "missing sensors"** (owner report): the VM has no GPU and no temperature sensors (only `zenergy`); KDE's monitor shows GPU/temperatures on real hardware. To check on a real PC.
- **Weather next to the clock** (owner): KDE's weather widget (kdeplasma-addons, already in Bazzite) added to the panel template before the system tray, temperature shown in the panel (`Appearance/showTemperatureInCompactMode=true`). Data from the BBC weather service (the widget's `bbcukmet` provider: worldwide, no API key). The city is chosen in the welcome screen (search via the BBC locator the widget itself uses) or by clicking the widget; °F only for US and a few other countries, else °C (`Units/temperatureUnit` 6001/6002, KUnitConversion ids). Verified in the VM: "28 °F" before the unit fix.
- **Welcome to ROK OS** (`rok-welcome`, first login + Start → Welcome): pages Welcome → Choose your look (Dark/Light, applies at once) → Where are you? (weather city) → **Gaming profile** → You're all set (live install status). Gaming profile (owner): Steam (on; already in the image, off = hidden from Start, still 0 RAM), Epic+GOG+Amazon via Heroic, Discord via **Vesktop** (screen share with audio on Wayland), **Minecraft Launcher** (Flathub `com.mojang.Minecraft`, the official launcher; Java Edition — Bedrock is Windows/Xbox only), Ubisoft Connect / EA app / Battle.net (Lutris scripts open the official installers). `rok-install-apps` installs per user from Flathub (no password) in its own user unit, so installs continue after the window closes; notification when ready or failed.
  - Toolkit: **GTK 4 + libadwaita (Python)**, already in the base image, styled with the ROK palette, instead of Qt/QML+Kirigami as DESIGN.md planned: Python Qt bindings (PySide6) would add ~150 MB, and a C++ Qt app needs a compiler stage in the build. Revisit when rok-center (settings) is built.
  - The Anaconda installer is not changed (hard to customise safely); first login is the Windows-OOBE-like place for these questions.
- **Disk compression:** disks made by `bootc install` had no btrfs compression (Fedora's installer writes `compress=zstd:1` into fstab). `rok-btrfs-compress.service` (after `bootloader-update.service`): (1) remounts `/var` with `compress=zstd:1` for this boot; (2) because other services remount the disk and drop the option (seen: `bootloader-update.service`/bootupctl, 1 s after ours, kernel "use no compression"), it also sets the persistent btrfs property `compression=zstd` on every folder under `/var/home`, `/var/lib/flatpak`, `/var/roothome` once (stamp `/var/lib/rok/btrfs-compress-v1`); new files and folders inherit it, remounts do not touch it. Existing files are not rewritten. Verified in the VM: new folder inherits `compression=zstd`, 47 MB test file → 1.4 MB on disk. Nothing on ext4/xfs.
- **Memory:** `vm.swappiness` 60 → 100 and `vm.page-cluster` 3 → 0 (`/usr/lib/sysctl.d/60-rok-memory.conf`): swap is zram (Bazzite: 50 % of RAM, zstd), so moving idle pages there is cheap and single-page reads fit compressed RAM.
- **KDE Connect:** the hidden autostart was not enough — the tray icon (plasmoid) started `kdeconnectd` (65 MB, network listener) in every session. Its metadata gets `X-Plasma-DBusActivationService=org.kde.kdeconnect`, so the tray shows it only while the daemon runs (started by opening KDE Connect).
- **Security note for phase 3:** Bazzite keeps Fedora Workstation's firewall zone (`FedoraWorkstation`: ports 1025–65535 TCP/UDP open inbound). To review (keep KDE Connect/Steam Link/game hosting working).

## 2026-12-13 — Owner test of the welcome screen: fixes, ISO double-click

Owner feedback after running "Welcome to ROK OS" in the VM:
- **"Why does the taskbar ask for my location again?"** The city was saved only if a search result was clicked; typing the name and pressing Next saved nothing, and the widget's own search (all four providers) showed dozens of results. Now the city is pre-filled from the time zone chosen in the installer (`/etc/localtime`, Europe/Bucharest → Bucharest), the best match is pre-selected (✓), and it is applied when the user presses Next (or at once on a click). Verified in the VM: page shows "Bucharest, Romania ✓", the user only presses Next. Test disks have UTC (no installer); the search is then empty.
- **"I didn't see the install status"**: `rok-install-apps` now sends a notification when installs start ("You can keep using your PC…") and one per app when it is ready; the welcome page shows "Downloading and installing… part N" (one part per Flatpak ref: runtime, GL drivers, i386 compat, codecs, app). Measured: Heroic with its runtime parts = 2.6 GB, ~3 min on the VM; the welcome text says "About 2.5 GB with its parts" (was a wrong "320 MB").
- **"This doesn't look like GOG, I don't know what it is"**: Heroic's name says nothing to users. Its Start-menu entry is copied to `~/.local/share/applications` with Name "Epic Games & GOG" (comment: "Epic Games, GOG and Amazon Games in one app (Heroic)"); Vesktop → "Discord". The welcome list uses the same names.
- **Desktop shortcuts** (owner): switch "Put shortcuts on the desktop" (on) on the gaming page → `rok-install-apps --desktop` copies each app's entry to the desktop as a trusted (executable) launcher.
- **Simple like Windows**: last button is "Finish"; Start → Game Stores now opens the same gaming page (`rok-welcome --games`: already installed apps are shown as "Installed") instead of the old kdialog checklist, whose checkboxes were invisible in the dark theme. `rok-games` stays for now (unused by the menu).
- **ISO double-click** (owner: "run an ISO and install the .exe, or run it directly"): `rok-iso` is the default for `.iso` (`application/x-cd-image`, `x-iso9660-image`, `vnd.efi.iso`; was GNOME Disk Image Mounter / Ark). It mounts the image read-only through udisks (no password for the active local user), asks "Run installer / Open folder" when `autorun.inf` `open=` or `setup.exe`/`install.exe` is found (asked first: a window opened before the question covered it), runs the installer through `rok-run`, otherwise opens the disc in Dolphin; eject from Dolphin's Places. Verified in the VM with a test ISO (autorun.inf + setup.exe).

## 2026-12-13 — Weather city really applied, location detection, Epic and GOG separate

Owner test round 2 ("I chose my city in the welcome screen, why does the taskbar weather ask again?", "detect it automatically", "I chose GOG and Epic appears; GOG should show only GOG sign-in, Epic only Epic"):
- **Root cause (weather):** Plasma 6.8's weather widget stores the place as `WeatherStation/provider`, `placeInfo` ("Bucharest, Romania|683506") and `placeDisplayName`; `source` is the old key, read only once as a migration when the applet loads. The welcome wrote only `source`, so the running widget never saw it. `rok-welcome` now writes all four keys; the widget picks them up live (verified in the VM: "-3 °C" for Cluj-Napoca next to the clock, no restart). Unit ids verified against KUnitConversion `unit.h`: Kelvin 6000, **Celsius 6001**, Fahrenheit 6002.
- **KDE bug found:** at exactly 0 °C the widget shows only the icon, no "0 °C" text (seen for Bucharest, observation 0 °C; Cluj at −3 °C showed the text). Upstream issue to report; not patched (the applet is compiled QML in a .so).
- **Detect my location** (button next to the city search): asks GeoClue (Fedora's location service; BeaconDB Wi-Fi + IP) once. KDE has no GeoClue agent, and GeoClue gives no client without one (GetClient timed out after 40 s), so the welcome starts the stock agent (`/usr/libexec/geoclue-2.0/demos/agent`) only for this request and stops it after; `/etc/geoclue/conf.d/90-rok-welcome.conf` allows only `org.rokos.Welcome`. Coordinates → nearest settlement via the BBC locator (`?la=&lo=`), the same service the widget uses. Verified in the VM: 0.7 s, ±25 km (IP-based on a desktop without Wi-Fi), result "Sinaia, Romania" applied to the taskbar. The agent's autostart stays hidden (no app can ask for location in the background).
- **Epic and GOG separate:** "Epic Games" = Heroic (Flathub `com.heroicgameslauncher.hgl`, GPL-3.0; its sign-in page still lists Epic, GOG and Amazon — Heroic has no option to hide stores); "GOG" = **Minigalaxy** (Flathub `io.github.sharkwouter.Minigalaxy`, GPL-3.0, GOG-only client: opens straight to the GOG sign-in, `docs/screenshots/2026-12-13-gog-login.png`; 637 MB + GNOME runtime). Menu/desktop names "Epic Games" and "GOG". Verified in the VM: both installed by `rok-install-apps --desktop epic gog` (3 min 41 s), desktop shortcuts shown.

## 2026-12-13 — Own weather widget, clearer light theme, Steam hidden until chosen

Owner test round 3 ("only a sun, not how many degrees", "light mode is too white, you can hardly see anything", "Steam and Steam Big Picture come preinstalled; it must come clean", "icons must not confuse Windows users"):
- **Weather widget `org.rokos.weather`** (QML plasmoid, GPL-3.0, `/usr/share/plasma/plasmoids/org.rokos.weather`) replaces KDE's in the panel template. Cause: KDE's widget shows no text at exactly 0 °C, in the panel and as a badge (tested: Bucharest 0 °C → icon only; Cluj −3 °C → "−3 °C"). Ours: icon + temperature (also "0 °C"), click → current conditions + 5-day forecast, right-click/heading button "Change city…" → `rok-welcome --weather` (city page only, Save). Data: BBC Weather JSON (observation + aggregated forecast; same provider as KDE's widget), every 30 min, nothing when the panel is not running. Config: `General/placeId`, `placeName`, `fahrenheit`. Verified in the VM: "☀ 0 °C" (Bucharest), "−6 °C" (Sinaia after Detect my location), updates live.
- **°C/°F:** the "Show temperature in Fahrenheit" switch ended up on in both owner runs (6002 saved for Bucharest); replaced by an explicit "Temperature: Celsius (°C) / Fahrenheit (°F)" choice, preset by country.
- **Light theme:** window `#f3f2f9` → `#e6e4ef`, header `#ebe9f4` → `#d9d6e7`, button `#fbfbfe` → `#f7f6fb`, alternate → `#efedf6`, inactive text `#6a6780` → `#5e5b74` (contrast still ≥ 4.6:1 on every surface; views stay white so content stands out from the window). Breeze window frames: `/etc/xdg/breezerc` `OutlineIntensity=OutlineMedium`, `ShadowSize=ShadowLarge`, `ShadowStrength=230` (both themes). Light wallpaper re-rendered deeper (bg `#d8d4ef`→`#b4ace3`, accent glow) so white windows stand out. GTK apps that draw their own white UI (e.g. Minigalaxy) stay white.
- **Steam:** `steam.desktop` and `bazzite-steam-bpm.desktop` hidden in the image (`25-desktop.sh` §5); the RPM stays (Bazzite integration, nothing runs until opened). Welcome's Gaming profile has Steam **off by default**; when ticked, `rok-install-apps` writes a visible copy of `steam.desktop` to `~/.local/share/applications` (+ desktop shortcut). Big Picture is reached from inside Steam.
- **Icons:** proposal only — a Windows-11-style icon theme (Fluent icon theme by vinceliuice, GPL-3.0, original artwork, no Microsoft files) would make folders/apps look familiar. Trial in the VM stopped: it installs through its own `install.sh` from GitHub, which needs the owner's approval to run; to vendor it into the image it would be pinned and installed at build time.

## 2026-12-13 — Firewall: nothing inbound by default (phase 3)

- **Before (Bazzite = Fedora Workstation):** default zone `FedoraWorkstation` = services `dhcpv6-client samba-client ssh` + **ports 1025–65535 TCP/UDP open inbound**. Any program that listens (a dev server, a game, a Windows app under Wine) was reachable from the whole network. Verified on VM 111: a test web server on port 8080 answered from the build VM (HTTP 200).
- **After:** own zone `rok` (`/usr/lib/firewalld/zones/rok.xml`), made the default by `build_files/50-firewall.sh` (`DefaultZone=rok` in `/etc/firewalld/firewalld-workstation.conf`, the file Bazzite's `firewalld.conf` links to; `firewall-offline-cmd --check-config` at build time). Services: `dhcpv6-client`, `mdns` (printers/devices discovery), `samba-client` (browsing shared folders), `kdeconnect` (1714–1764, phone link), `steam-streaming` + `steam-lan-transfer` (Remote Play, LAN game copies). Each of these listens only while its app runs. No `ssh` (sshd is also disabled by Bazzite's preset; 50-firewall.sh disables it again). Same test: port 8080 blocked.
  - Trade-off: hosting a game/server on a custom port (e.g. Minecraft "Open to LAN", a game server) needs a port opened by the user. To be offered as a clear switch in rok-center ("Allow other PCs to join games I host") — phase 6.
- **Android (Waydroid) had no network at all:** `waydroid0` fell into the default zone, which did not allow DHCP (67) or DNS (53) — found on VM 111 (`connect: Network is unreachable`, no address on eth0). New zone `rok-android` (interface `waydroid0`, target REJECT, services `dhcp` + `dns`) and policy `rok-android-out` (ingress `rok-android` → egress `ANY`, ACCEPT). Result on VM 111: Android gets 192.168.240.x, pings 1.1.1.1, resolves names; it **cannot** reach services on the PC itself (TCP 22 to 192.168.240.1 → "No route to host"), so an untrusted .apk cannot talk to local daemons.
- **Test VMs:** SSH must be added to the zone by hand on test machines (`firewall-cmd --permanent --zone=rok --add-service=ssh && firewall-cmd --reload`) **before** updating them to an image with this change, or access is lost (happened on VM 111; recovered by mounting its disk on the Proxmox host — remember `restorecon` on files edited from outside, else firewalld cannot read them and falls back to `public`). VM 111 now has the Proxmox guest agent enabled (`qm set 111 --agent 1`); it is SELinux-confined and cannot change the firewall — that is fine.

## 2026-12-13 — Icons: Fluent (Windows-11-like), purple folders

- Owner approved (2026-12-13) the proposal from round 3: icons must not confuse people coming from Windows.
- **Before:** `breeze-dark` (Bazzite/KDE default). **After:** `Fluent-purple-dark` (ROK Dark) / `Fluent-purple-light` (ROK Light) in `/etc/xdg/kdeglobals`, the Global Theme defaults and GTK 3/4 `settings.ini`; `rok-welcome` switches icons together with the colour scheme (`/usr/libexec/plasma-changeicons`).
- Source: github.com/vinceliuice/Fluent-icon-theme, **GPL-3.0**, original artwork (no Microsoft files), pinned commit `c8a244f5` (2026-08-31), tarball sha256 checked; installed by its own `install.sh purple -d /usr/share/icons` in `build_files/27-icons.sh` (the script only copies/links files and runs gtk-update-icon-cache). Purple = closest folder colour to the ROK accent.
- Cost: 0 RAM in the background; 29 MB of SVGs (~20,000 small files), ~7 MB compressed in an update download.
- `Inherits` patched to `breeze(-dark),hicolor` so icons Fluent lacks (KDE-only apps) fall back to Breeze instead of generic ones.

## 2026-12-13 — Icons: Papirus instead of Fluent (supersedes the entry above, same day)

- Owner, after seeing Fluent: "I don't want a faithful copy of Windows, and there could be copyright issues; I want it **familiar** for Windows users." Fluent is original GPL artwork with no Microsoft files (legal risk low), but its name and style come from Microsoft's design language. New rule in `CLAUDE.md`: familiar through layout and behaviour, never Microsoft's look. Fluent was never shipped to users (test VM only).
- **Now:** **Papirus** (Fedora packages `papirus-icon-theme`, `-dark`, `-light`, version 20250501; GPL-3.0-only AND CC-BY-SA-4.0 AND LGPL-3.0-or-later). The most used icon theme on Linux desktops, its own flat style, very readable; signed Fedora RPMs, updated with the image (no pinned GitHub download).
- Defaults: `Papirus-Dark` (ROK Dark), `Papirus-Light` (ROK Light) in kdeglobals, Global Theme defaults, GTK settings; `rok-welcome` switches them with the colour scheme.
- Folder colour: `violet` (#7e57c2, nearest to ROK accent-600 #796cbf), applied in `build_files/27-icons.sh` by retargeting `places/` symlinks (`folder-blue*` / `user-blue*` → `*-violet*`), the same method as upstream `papirus-folders`; the build fails if fewer than 100 links change (layout changed upstream).
- Cost: 0 RAM; ~120 MB of SVGs on disk (Papirus covers far more apps than Fluent).

## 2026-12-13 — Performance vs Fedora 45 / CachyOS (owner: "beat them or at least match them")

Owner sent an article comparing Fedora 45 and CachyOS: idle RAM 1.57 GiB (Fedora) / 1.64 GiB (CachyOS); headless Firefox page + screenshot 1.94 s cold / 1.28 s warm (Fedora), 2.01 / 1.33 s (CachyOS), 16 GB PC.

Same tests on ROK OS, VM 111 (Xeon E5-2609 v2 2.5 GHz, no turbo, 4 vCPU, 8 GB, no GPU — much slower than the article's PC, so absolute times are not comparable; script `bench.sh` kept in docs/TESTING.md §5):
- **Idle RAM** (`free -m` used, 4 min after autologin, welcome finished): 1164 MiB before this round, **1114 MiB** after = **−31 % vs Fedora 45 (1608 MiB)**, −34 % vs CachyOS (1679 MiB). (With "Welcome to ROK OS" still open: +~250 MB until the user finishes it.)
- **Boot** (`systemd-analyze`): 26.0 s → 17.1 s / 18.4 s (two boots) after the trims below.
- **Firefox** (example.com, `--headless --screenshot`): cold 3.2 s, warm 1.65 s on this VM. Flatpak vs native RPM Firefox 162 on the same VM: warm 1.66–1.97 s (Flatpak) vs 1.73–2.06 s (RPM) → the Flatpak sandbox costs nothing measurable; Bazzite's Flatpak Firefox stays. The gap to the article is the hardware; a fair comparison needs the owner's PC (Ryzen 5 7600X).
- **Trims** (`35-services.sh`): `cardwired` (Bazzite GPU switching daemon, 65 MB root) only with 2+ DRM cards (`ExecCondition`); Baloo indexing off by default (`/etc/xdg/baloofilerc`, user can enable in Settings > Search); user units `plasma-gmenudbusmenuproxy` (global menu, unused) and `kunifiedpush-distributor` (push for KDE chat apps, none shipped) masked globally.
- **Kept on purpose:** `plasma-foreground-booster` (raises the focused app's priority: helps games), `kaccess` (accessibility, e.g. sticky keys), `xembedsniproxy` (tray icons of Windows programs under Wine), tuned/tuned-ppd (power profiles).

### Same benchmark on the owner's PC (Hyper-V VM "ROK OS Test", Ryzen 5 7600X, 6 vCPU, 8 GB), 2026-12-13

- **Firefox warm** (example.com, headless page + screenshot, 5 runs): **0.71–0.84 s** vs article Fedora 45 1.28 s / CachyOS 1.33 s (~40 % faster; the article's test page is not known, so indicative). wikipedia.org: 2.9–4.5 s (network-bound).
- **Cold start, boot and RAM here are NOT comparable:** the VM's disk `D:\ROK-VM\rok-os.vhdx` sits on a 7200 rpm SATA **hard disk** (Seagate ST1000NM0033), not an SSD. Firefox cold 11 s, login screen at 48.6 s (systemd "55 s": `tuned` +16.7 s and `greenboot-healthcheck` +23 s are slow only on this disk — on Proxmox SSD: login at 12.2 s, tuned 1.7 s). Idle RAM 1238–1250 MiB (6 vCPU; one more Plasma worker than on VM 111). To redo after moving the VHDX to the NVMe drive (C:, 206 GB free): `Move-VMStorage -VMName "ROK OS Test" -DestinationStoragePath C:\ROK-VM` (Administrator).
- **Re-measured on NVMe (2026-12-14,** VHDX moved to `C:\ROK-VM` with `Move-VMStorage`; this VM still runs the build before the Firefox preinstall, plus that change applied by hand):
  - **Boot** (`systemd-analyze`, two reboots): **8.5 s / 8.9 s** (kernel 0.6 + initrd 1.4 + userspace 6.5–6.8) — the 55 s was only the hard disk.
  - **Idle RAM** (90 s after boot): 1254–1275 MiB = −21 % vs Fedora 45 (1608 MiB), −24 % vs CachyOS (1679 MiB). Higher than VM 111 (1114 MiB) because of 6 vCPU and the older build; to recheck after this VM is reinstalled from the ISO.
  - **Firefox example.com:** cold **1.11 s**, warm **0.42–0.44 s** (article warm: Fedora 45 1.28 s, CachyOS 1.33 s). wikipedia.org: cold 1.57 s, warm 0.79–0.87 s.
- Benchmark gotcha: Flatpak Firefox writes the screenshot only where it may write: `~/.var/app/org.mozilla.firefox/` always works; `~/Downloads` only when it is the XDG download dir (on the Hyper-V test disk `xdg-user-dir DOWNLOAD` = home → not writable).

## 2026-12-13 — Firefox was missing on non-ISO installs: `flatpak preinstall`

- Found on the Hyper-V VM: no Flatpaks at all, no browser (Firefox is pinned on the taskbar). Bazzite installs its Flatpaks from the ISO installer (Anaconda); `bazzite-flatpak-manager` only configures them. Our ISO config has no Flatpak step, and `bootc install`/`bootc switch` installs never get them.
- Fix: upstream mechanism `flatpak preinstall` (Flatpak 1.18, flatpak-preinstall(5)): `/usr/share/flatpak/preinstall.d/rok.preinstall` lists `org.mozilla.firefox` (stable); `rok-flatpak-preinstall.service` runs `flatpak preinstall --system` after network-online (background, idle I/O, does not block login; retries every 2 min while offline). Verified on the VM: installed Firefox in 1 min 52 s (HDD), second run "Nothing to do", and after the user uninstalls Firefox it is **not** reinstalled ("Nothing to do").

## 2026-12-14 — Snapshots / encryption / installer need a real ISO install

- `bootc install to-disk` (our test disks) makes one btrfs filesystem with **no subvolumes** (`btrfs subvolume list /sysroot` is empty; `/var/home` is a plain folder). Fedora Atomic's Anaconda installer creates `root` + `home` subvolumes, which snapper needs for hourly snapshots of `/var/home` ("Previous versions"). LUKS + TPM and the installer screens are also install-time.
- So the rest of phase 3 must be tested on an ISO install. bootc-image-builder cannot run on the Proxmox host (no x86-64-v3); the owner's PC can (WSL2 + podman) — needs the owner's approval.
- snapper 0.13 is already in Bazzite (timers disabled, no configs).

## 2026-12-14 — Test disk with the real install layout (WSL2 on the owner's PC), no ISO yet

- WSL2 + Fedora 45 + podman on the owner's PC (owner approved). Tried in order:
  1. **bootc-image-builder** `--type iso`: `requested repository not found: for distribution "bazzite-45"` (os-release `ID=bazzite`, kept on purpose). `--force-repo` Fedora 45 gets past that, then fails: the bib container is CentOS 9 and its `rpm` cannot read Fedora 45 packages (`error reading from file sha256:…`). `--build-container` does not change that step.
  2. **Fedora's `image-builder` 92** (rpm 6.1): `bootc "anaconda-iso" is not supported … switch to "bootc-installer"` (needs a separate installer container with Anaconda).
  3. **`image-builder build raw`** with `--bootc-ref`, `--bootc-default-fs btrfs`, disk customization with subvolumes `root` → `/`, `var` → `/var`, `home` → `/var/home` (`disk_config/disk-btrfs-test.toml`) → **works**: same subvolumes as Anaconda on Fedora Atomic (`/boot` xfs, ESP). Script `tools/build-test-disk.sh`; VM "ROK OS Btrfs" via `tools/hyperv-btrfs-vm.ps1`.
- Test access (tester user, ssh key, ssh in zone `rok`, insecure local registry) comes from a TEST ONLY derived image `tools/vmtest/`, applied once at first boot as local state, so it survives `bootc upgrade` to the real image.
- The user ISO stays open: Bazzite builds its ISOs with its own tool (titanoboa, live ISO); evaluate it for phase 7 instead of bib.
- Build VM gotcha: the Justfile needs a git repo (`git rev-parse`); when syncing with tar, `git init` + one local commit on the build VM (never pushed).

## 2026-12-14 — Restore points of user folders (snapper on /var/home)

- Bazzite: snapper 0.13 + Btrfs Assistant installed, **no config**, timers disabled. ROK: `rok-snapshots-setup.service` (first boot, only if `/var/home` is a btrfs subvolume, i.e. an installer layout) creates snapper config `home`; `snapper-timeline.timer` + `snapper-cleanup.timer` enabled in the image (no-ops without a config).
- Retention: hourly 2–12, daily 2–7, weekly 0–4, no monthly/yearly; number 2–10. `FREE_LIMIT=0.2` + ranges → cleanup deletes the oldest down to the minimum when free space falls under 20 %. Cost: only changed blocks; no background CPU except one snapshot per hour.
- Game libraries and caches are excluded by making them nested subvolumes per user at login (`rok-home-subvols` user unit, no root needed): `~/.local/share/Steam`, `~/Games` (Heroic/Lutris default), `~/.cache` (moved with reflinks). Existing game folders are left alone. New subvolumes are unlabeled → `restorecon` as the user fixes it (verified: `user_home_t`, `data_home_t`, `cache_home_t`). The Wine prefix stays included (user's programs and settings).
- Privacy: `/var/home/.snapshots` is 0755 but each snapshot keeps every file's permissions — a user reads only their own files (verified: another user's home "Permission denied").
- Verified on "ROK OS Btrfs": a file deleted after a snapshot is readable by its owner from `/var/home/.snapshots/N/snapshot/<user>/`; deleting a user also removes their subvolumes.
- Restore UI still missing (Btrfs Assistant stays hidden — too technical): Dolphin "Previous versions" is the next task. `rok-selftest`: "Restore points".

## 2026-12-14 — "Previous versions" (rok-versions)

- KDE has no "Previous versions" UI; Btrfs Assistant (shipped, hidden) is per-subvolume and technical. ROK: kio service menu `/usr/share/kio/servicemenus/rok-previous-versions.desktop` (all files + folders, top level, local files only) → `/usr/bin/rok-versions PATH`.
- Runs as the user, no root/polkit: snapshots are read-only and keep each file's permissions; dates read from `info.xml` (UTC → local). Path mapping `/var/home/<rel>` → `/var/home/.snapshots/N/snapshot/<rel>` after `realpath` (so `/home` works).
- Files: shows only versions that differ (size + mtime) from the current one and each other. Folders: every restore point that has the folder, with item count; "Open" shows the old folder read-only in Dolphin (that is how deleted files come back).
- Restore = current version to the Trash (`Gio.File.trash`, reversible) + `cp -a --reflink=auto` (instant, no extra space on the same btrfs) + `restorecon`. "Copy to…" uses the portal folder chooser; name clash → "name (YYYY-MM-DD HH.MM).ext".
- Not covered (explained in the window): outside Home, game libraries/caches (nested subvolumes), PCs without the installer layout.
- Tested on "ROK OS Btrfs" without input: screenshots via `spectacle -b -n -f` (docs/screenshots/2026-12-14-previous-versions-*.png); restore / deleted-file recovery exercised by calling the same functions as the tester user.

## 2026-12-14 — Disk Encryption app (TPM auto-unlock + recovery key)

- Bazzite ships `/usr/libexec/luks-enable-tpm2-autounlock` (`ujust setup-luks-tpm-unlock`): `systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+14` (Secure Boot state + MOK list), optional PIN, terminal y/N questions, finds the disk from `rd.luks.uuid`. We keep the same binding and tools and add a GUI + recovery key:
  - `/usr/libexec/rok/rok-disk-unlock` (root, via `pkexec`, polkit action `org.rokos.disk-unlock`, `auth_admin_keep`): `status | check | enable | disable | recovery`. Finds the LUKS partition under `/sysroot` with `lsblk -s` (works without `rd.luks.uuid`). Secrets only on stdin and in `PASSWORD`/`NEWPIN` env of `systemd-cryptenroll`, never argv or logs. Re-enrolling wipes the old TPM2 / recovery slot first.
  - `status` needs no password: polkit rule `50-rok-disk-unlock.rules` allows exactly the command line `… rok-disk-unlock status` for the active local session.
  - `/usr/bin/rok-encryption` ("Disk Encryption" in the Start menu, keywords incl. BitLocker): state, Turn on/off, PIN (optional, ≥4), recovery key shown once with "Save to file…" (private file mode). AMD note (faulTPM on Zen 1–3; Zen 4 needs a BIOS update — the owner's 7600X is Zen 4) shown in the enable dialog, as Bazzite warns. Secure Boot off → warning row.
- Gotchas found: `cryptsetup luksDump | grep -q` under `pipefail` and the text dump (token details come from plugins, incomplete when piped) gave wrong status → use `luksDump --dump-json-metadata`.
- initramfs: our `90-initramfs.sh` dracut (`--no-hostonly`) already contains `tpm2-tss` (checked with `lsinitrd`), so no `rpm-ostree initramfs` step (Bazzite's script has an inverted check there).
- Verified in the "ROK OS Btrfs" VM (Hyper-V vTPM) on a LUKS2 loop device: wrong password rejected; TPM enroll → `systemd-cryptsetup attach … tpm2-device=auto,headless=true` opens with no password; recovery key opens the disk; PIN enrol (`tpm2-pin: true`); disable; from the image: `pkexec … status` as tester needs no password, `disable` asks for the admin password. Screenshots `docs/screenshots/2026-12-14-encryption-*.png` (display states via test-only `ROK_ENCRYPTION_STATUS`).
- Not yet tested: unlocking the **root** disk at boot (needs an install with encryption — the installer question is phase 7).

## 2026-12-14 — Windows programs in a sandbox (rok-run + bubblewrap)

- Threat: a Windows program (or malware in a cracked installer) runs as the user and, through Wine's `Z:` drive, can read everything in Home — shown on VM 111: a 7-line `.bat` copied `~/.ssh/id_test` and listed Home with the sandbox off.
- Design (allow-list, `rok-run` function `sandbox`): `bwrap --dev-bind / /` with `--tmpfs` over `/var/home`, `/sysroot` (same disk seen again), `/tmp` (X11 socket bound back), `$XDG_RUNTIME_DIR`; then bind back only: the prefix, `~/.local/share/umu` + `~/.local/share/Steam/compatibilitytools.d` (runtime + Proton), a private cache (`~/.local/share/rok/windows-cache` → `~/.cache`), XDG user folders (Documents, Downloads, Desktop, Pictures, Music, Videos — never Home itself, which `xdg-user-dir` returns as fallback), `~/Games`, lines of `~/.config/rok/windows-folders` (hidden from the sandbox, so a program cannot grant itself more), fonts read-only, and the opened file's folder read-only when not already visible.
- Not files only: `--unshare-pid` + new `/proc` (Fedora's `kernel.yama.ptrace_scope=0` would allow ptrace of every user process), `--new-session` (no TIOCSTI), runtime dir with only `wayland-*`, `pipewire-0` (not `-manager`), `pulse`, the Xauthority file; session D-Bus only through `xdg-dbus-proxy --filter` with talk to Notifications, ScreenSaver, PowerManagement.Inhibit — the raw bus would allow `systemd-run --user` (escape). System bus unchanged (polkit-protected).
- Verified (VM 111, GE-Proton 11-18, steamrt4): inside, Home shows only the allowed folders; `~/.ssh` "Path not found" from Windows; `systemd-run --user` blocked; notifications work; 4 processes visible instead of 232; writes to Documents/Desktop/prefix work; 7-Zip GUI opens (`docs/screenshots/2026-12-14-windows-sandbox-7zip.png`). Bug found and fixed: binding the opened file's folder read-only on top of Documents made Documents read-only.
- Limits (documented): X11 programs can still see other X11 windows' input (Xwayland); Steam/Heroic/Lutris games are not launched by `rok-run` (Heroic/Lutris are Flatpaks with their own sandbox; native Steam is not sandboxed). `ROK_WINDOWS_SANDBOX=off` for troubleshooting. `rok-selftest`: "Windows sandbox".

## 2026-12-14 — "Device Security" (Secure Boot key + encryption in one app)

- "Disk Encryption" became **Device Security** (like Windows' page): files renamed `rok-encryption` → `/usr/bin/rok-security`, `rok-disk-unlock` → `/usr/libexec/rok/rok-security-helper`, polkit `org.rokos.disk-unlock` → `org.rokos.security` (+ rule `50-rok-security.rules`, `status` without password), desktop `org.rokos.Security.desktop`. Test hook now `ROK_SECURITY_STATUS`, plus `ROK_SECURITY_STEPS=1` (opens the MOK steps dialog for screenshots).
- Secure Boot: Bazzite's kernel/modules are signed with the Universal Blue key (`/etc/pki/akmods/certs/akmods-ublue.der`); with Secure Boot on, ROK OS starts only after that key is in the MOK list. Bazzite: `ujust enroll-secure-boot-key` = `mokutil --timeout -1` + `mokutil --import` with password `universalblue` (public, only confirms once). Our helper `secureboot-enroll` does the same; `status` adds `secureboot_key=enrolled|pending|missing|unsupported` (`mokutil --test-key`; no `/sys/firmware/efi` → unsupported).
- UI: Secure Boot on/off, key state, **Prepare** → dialog with the 5 exact steps (blue "Perform MOK management" → Enroll MOK → Continue → Yes → password `universalblue`, US layout → Reboot → enable Secure Boot in firmware). Pending state keeps a "Show the steps" button.
- Verified on "ROK OS Btrfs" (UEFI, Secure Boot off): `missing` → `secureboot-enroll` → `pending` → `mokutil --revoke-import` + `--timeout 10` → `missing` (a test VM must not wait at the MOK screen: we never inject input). The MOK screen itself still needs a real PC (owner).
- `rok-selftest` as a normal user cannot read the pending MOK request (root-only EFI variable) → message "not enrolled yet (Device Security)".

## 2026-12-14 — Virus protection (ClamAV) in Device Security

- Fedora packages `clamav clamav-freshclam clamd` (~20 MB) in the image (`build_files/55-antivirus.sh`), every unit off. The virus database (~110 MB: main/daily/bytecode.cvd) is downloaded on the user's PC only when a mode is chosen; `clamav-freshclam-once.timer` (Fedora, daily, persistent) updates it.
- Measured on VM 111 (Xeon 2.5 GHz): `clamscan` per check = 38 s and 1.1 GB RAM (database loaded every time) → unusable per download. So **clamd** with the database kept in memory (~950 MB RSS) only while needed:
  - `rok-clamd.socket` (`/run/clamd.scan/clamd.sock`, 0666) socket-activates `rok-clamd.service` (`clamd --foreground`); first check after a pause waits ~20 s for the database, then checks take <1 s (EICAR 0.16 s).
  - `rok-clamd-idle.timer` (every 5 min) stops clamd 15 min after the last check (stamps `/run/rok-av/last-<uid>`, tmpfiles 1777). "Always on" never stops it.
  - Users check with `clamdscan --fdpass` (clamd never needs access to home folders). Needed: `/run/clamd.scan` 0711 (`/etc/tmpfiles.d/clamd.scan.conf` overrides Fedora's 0710) and SELinux boolean `antivirus_can_scan_system` (off by default; AVC `antivirus_t` read `user_home_t`) — set by the helper only while protection is on.
- `rok-av-scan` (user): files → quarantine `~/.local/share/rok/quarantine` (mode 000, `index.tsv`) + notification (normal urgency: critical ones stay on screen and pile up). `--downloads` from user path unit `rok-av-downloads.path` (PathChanged `~/Downloads`); uses `-cnewer`: a finished download is a renamed `.part` file that keeps its old mtime. `rok-run` checks each new `.exe/.msi/.bat` before its first run (SHA-256 cache `~/.local/state/rok/av-checked`); a threat → dialog "contains a virus… was not started".
- "Always on": `clamav-clamonacc.service` drop-in `clamonacc -F --fdpass --move=/var/lib/rok-av/quarantine --log=/run/rok-av/onaccess.log`, `SuccessExitStatus=SIGKILL` (Fedora stops it with SIGKILL → shows as failed otherwise). `OnAccessMountPath` (fanotify on the whole mount: `/var/home` on installer layouts, `/var` otherwise, chosen by the helper), **not** `OnAccessIncludePath`: its inotify tree ("DDD") failed on a normal home ("could not add element to hash table") and then nothing was checked on open. Users get notified by `rok-av-onaccess.path` reading the log (2 s debounce: changes during the run do not re-trigger a path unit).
- Mode switch: `rok-security-helper antivirus off|ondemand|realtime` (pkexec), state in `/etc/rok/antivirus` + marker `/etc/rok/antivirus-on` (ConditionPathExists of the user path units). UI: Device Security → Virus protection (radio rows with plain costs, confirmation dialog, virus list date, quarantine count + "Delete all").
- Verified on VM 111 (usr-overlay with the packages): EICAR via `clamdscan` → quarantined; simulated browser download (`.part` → rename) → quarantined in ~5 s with notification; infected `setup.exe` via `rok-run` → blocked; clean `.bat` checked once then cached; "Always on": EICAR written + opened in Documents/Pictures/Music → quarantined, notification in the user journal; switching modes leaves no failed units; idle stop frees ~1 GB. `rok-selftest`: "Virus protection".
- Found only by updating a real install from the image ("ROK OS Btrfs"): (1) `/var/lib/clamav` did not exist — a bootc update never adds new folders to `/var`, so freshclam failed → tmpfiles `d /var/lib/clamav 0755 clamupdate clamupdate`; (2) a check before the virus list existed woke the socket repeatedly while `rok-clamd.service` was skipped by its condition → systemd "trigger limit hit", socket failed → `rok-av-scan` does not call clamd until `main` + `daily` exist and keeps the Downloads stamp so those files are checked later; (3) freshclam drop-in `Restart=on-failure`, `RestartSec=2min` (offline at first switch-on). After the fixes: list downloaded in 4.8 s on the Ryzen VM, EICAR in Downloads quarantined, no failed units.
- Test gotcha: write EICAR from base64 (`WDVPIVAl…SCo=`); shell quoting turns `$EICAR` / `$H` into variables and the file is no longer detected.

## 2026-12-14 — Updates and app permissions in Device Security

- **Updates:** Bazzite already does what the plan asks: `uupd.timer` (enabled; daily 04:00, `Persistent=true`, 15 min random delay) runs `uupd`, which stages the new image with bootc and updates Flatpaks/Distrobox; the new image is used from the next restart (never forced; `--apply` is not used); the previous deployment stays in the boot menu (rollback). `bootc-fetch-apply-updates.timer` and `rpm-ostreed-automatic.timer` stay disabled (uupd replaces them). We keep it and add:
  - **Pause** (7 days in the UI; helper accepts 1–35): `/etc/rok/updates-paused-until`; drop-in `uupd.service.d/50-rok.conf` `ExecCondition=/usr/libexec/rok/rok-updates-allowed` → the run is *skipped* (not failed) while paused, and the file is removed once the date passes. `uupd-manual.service` ("Update now") is not affected and also clears the pause.
  - Status from `bootc status --json` (`booted`/`staged` version) → "Update ready: restart to finish" with **Restart now** (asks first).
  - Verified on "ROK OS Btrfs": pause → `systemctl start uupd.service` → "Skipped due to 'exec-condition'"; resume → file gone.
- **App permissions:** Bazzite ships KDE's `flatpak-kcm` ("Application Permissions", `systemsettings kcm_app-permissions`, NoDisplay desktop file): per-app Flatpak permissions (files, devices, network, portals). No Flatseal needed. Device Security → App permissions → **Open** (screenshot `docs/screenshots/2026-12-14-app-permissions.png`). Bazzite's "Cardwire" shows in its list (it has a desktop file); harmless.
- Device Security order: Updates, Virus protection, App permissions, Secure Boot, Disk encryption, Recovery key (most used first).

## 2026-12-15 — Windows stores install by themselves (`rok-install-apps`)

- Owner: Ubisoft Connect asked what to install (Lutris installer dialog); every store must work like GOG: tick it, it installs, done.
- Now: Ubisoft Connect, EA app and Battle.net download their official installer from the store's own site and run it **silently** with `rok-run` (Proton/umu, sandbox, virus check) into the shared Windows folder: Ubisoft `/S`, EA app `EAX_LAUNCH_CLIENT=0`, Battle.net `--lang=enUS --installpath=...` (it opens its own sign-in window at the end, as on Windows). URLs/options from the Lutris install scripts (GPL-3.0). Ready = the store's .exe is on disk; `rok-run --import-shortcuts` (new) adds the Start-menu entry right away. Lutris is no longer used for stores.
- `rok-games` now just runs `rok-welcome --games`. Steam stays preinstalled (shown in the menu when ticked).

## 2026-12-15 — Updates as simple as Windows Update; desktop icons from Windows installers

- Owner: updating the kernel/OS must be as simple as on Windows; installs must offer a desktop icon.
- **Updates** (Start menu, `org.rokos.Updates.desktop` → `rok-security --updates`): own window with a big state at the top (You're up to date / Updating… / Restart to finish updating / paused), "Check now", "Restart now", "Pause 7 days"; refreshes every 10 s while downloading. Same backend as Device Security (uupd + `rok-security-helper updates`). Updates stay automatic, daily, applied at restart, never forced.
- **Restart notification**: user units `rok-update-notify.path` (PathChanged `/run/ostree/staged-deployment`) + `.service` (also at login), script `rok-update-notify`: one notification per staged update (stamp = mtime of the staged-deployment file) with "Restart now" / "Later".
- **Desktop icons**: `rok-run` puts a Windows installer's desktop shortcut (`*/Desktop/*.lnk`, i.e. the installer's own "Create a desktop icon" box) on the real desktop too, and removes it with the program. Welcome's "Put shortcuts on the desktop" (on by default) also covers the Windows stores (`ROK_DESKTOP_ICONS`).

## 2026-12-15 — Browser choice in Welcome; junk audit

- Owner: users choose browsers at first start; Firefox included, Chrome a must. New Welcome page **Browser** (after Look): Firefox (in the image, always), Google Chrome (on by default), Brave, Microsoft Edge (Flathub: `com.google.Chrome`, `com.brave.Browser`, `com.microsoft.Edge` — the makers' own builds, downloaded on the user's PC; nothing from Microsoft/Google in the image) + **Default browser** (Chrome when chosen, else the first). `rok-install-apps --default-browser <id>` sets it with `xdg-settings` once installed.
- Junk audit on the test VM (testing.20261214-b433779): visible apps are Firefox, Files, Terminal, Text Editor, Ark, Disks, Filelight, Info Center, Task Manager, Screenshot, Emoji, KDE Connect, Bazaar (store), Web Apps, Lutris, Cardwire, System Settings + ours. Running in the background: only the desktop, network, sound, firewall, printing (socket-activated), tuned; no kdeconnectd, no Baloo, no Bazzite announcements (earlier trims hold). Open questions for the owner: hide Lutris (no longer used by Game Stores), Web Apps, Cardwire (only useful on laptops with two GPUs).

## 2026-12-15 — "Work or school": join an Active Directory domain (phase 9, first part)

- Owner: adding a PC to the domain must be simple. Start → **Work or school** (`org.rokos.Domain.desktop` → `rok-security --domain`), like Windows' "Access work or school": Domain, Computer name (pre-filled `ROK-<6 chars of machine-id>` when the hostname is the default, ≤15 chars), administrator user + password → **Join** → "Restart now". When joined: domain + computer name + **Leave**.
- Backend `rok-security-helper domain status|discover|join|leave` (pkexec, password on stdin): `hostnamectl set-hostname`, `chronyc makestep` (Kerberos), `realm join --membership-software=adcli --client-software=sssd`; then `use_fully_qualified_names = False` and `fallback_homedir = /home/%u` (sign in as "alex", like Windows), `oddjob-mkhomedir` creates homes; **Domain Admins** = local admins (`/etc/sudoers.d/rok-domain-admins`, polkit `40-rok-domain-admins.rules`). SSSD's default AD access control (GPO "Allow log on locally") applies.
- Packages (`build_files/60-domain.sh`): `sssd-ad adcli oddjob-mkhomedir krb5-workstation` (~15 MB; realmd and samba-common-tools are already in Bazzite). Nothing runs before a join.
- Not yet: test against a real AD / Samba AD DC; sign-in screen with a typed user name; Group Policy beyond log-on rights; pushing .msi from AD (planned).

## 2026-12-15 — Group Policy on ROK OS (samba-gpupdate + "ROK OS" ADMX)

- Tested on a Samba AD DC (Proxmox VM 112 `rok-ad-test`, Debian 12 + Samba 4.22 from bookworm-backports, domain `roktest.lan`, 192.0.2.10). Fedora's samba-dc (MIT KDC, experimental) fails adcli's computer password set (`kpasswd_process: gensec_unwrap failed`) → not representative; Debian's Heimdal build is.
- Join: `realm join --membership-software=adcli --client-software=sssd --computer-name=<name>` (without `--computer-name` realmd used the old hostname). Then `/etc/samba/smb.conf` (workgroup from `adcli info`, `security = ads`, `kerberos method = secrets and keytab`), `adcli update --add-samba-data` (Samba's secrets.tdb, needed by samba-gpupdate's machine credentials) and SSSD `ad_update_samba_machine_account_password = True`.
- `rok-gpupdate` (timer: 1 min after start, every 90 ± 30 min; `gpupdate` / `gpupdate /force` for admins): machine ticket `kinit -k <HOST>$`, `samba-gpupdate --target=Computer` (Samba's Linux CSEs: Firefox/Chrome/Chromium policies, sudoers, scripts, messages, cert auto-enrollment, firewalld) + our CSE `rok_gp_ext` (GUID {6B1E4A2C-5F3D-4E8A-9C71-2D0B8F4A7E15}, registered in Samba's gpext.conf) → `/var/lib/rok/gpo/policies/<GPO>.json` → `rok-policy-apply`.
- Firefox is a Flatpak: policies are copied to its `org.mozilla.firefox.systemconfig` extension (`/var/lib/flatpak/extension/.../policies/policies.json`); verified inside the sandbox.
- "ROK OS" template (`/usr/share/rok/admx/rok-os.admx` + `en-US/rok-os.adml`, for the Central Store): Programs › Install apps from Flathub (list), Install Windows programs (.msi/.exe UNC list; copied with the computer account via smbclient Kerberos, installed per user at sign-in by `rok-gpo-programs`), Remote access › SSH for Domain Admins (sshd + firewall + `AllowGroups "domain admins" wheel`, `PermitRootLogin no`), Security › Virus protection mode, Block USB storage (modprobe `install usb_storage /bin/false`). Unlinking a GPO undoes its settings (state.json).
- **Gotcha:** `samba-tool gpo load` writes `gPCMachineExtensionNames` without the tool GUID (`[{35378eac-…}]`) and adds user extension names; **SSSD 2.13.2 segfaults** in `ad_gpo_process_gpo_done` on that GPO and every domain logon is refused. GPMC writes the correct pair `[{35378EAC-683F-11D2-A89A-00C04FBBCFA2}{D02B1F72-3407-48AE-BA88-E8213C6761F1}]`. Fixed the test GPO with ldbmodify. (Worth an upstream SSSD bug report.)
- **Gotcha (test VMs):** the SSH policy's `PermitRootLogin no` locks out the test key → vmtest keeps `/etc/ssh/sshd_config.d/40-rok-vmtest.conf` (PermitRootLogin prohibit-password, AllowGroups root wheel "domain admins").
- **Bug fixed in rok-run:** `msiexec /i`, `regedit /S` and `cmd /c` got Unix paths, which Windows reads as `/switches` (MSI installs never worked; the ROK Dark colours were never imported). Now `Z:\...` paths (`winpath`). `ROK_RUN_RC=1` returns the program's exit code.
- **Bug found by the test (fixed):** undoing the SSH policy forced sshd off and closed the firewall even when SSH had been on before (it locked the test access out of "ROK OS Encrypted"). `rok-policy-apply` now records sshd + firewall state before the policy (`ssh_before`) and restores exactly that.
- **Graphical domain sign-in needed a fix:** SSSD's GPO access control denies PAM services it does not know; Plasma's sign-in screen is `plasmalogin` / `plasmalogin-autologin` and the lock screen `kde*`. The join now sets `ad_gpo_map_interactive = +plasmalogin, +plasmalogin-autologin, +kde, +kde-fingerprint, +kde-smartcard`. Verified: AD user alex signs in to Plasma.
- **RADIUS (802.1X)**: FreeRADIUS on the test DC with `ntlm_auth --allow-mschapv2` (Samba `ntlm auth = mschapv2-and-ntlmv2-only`), test CA in SYSVOL. `eapol_test` PEAP-MSCHAPv2 with alex: right password SUCCESS, wrong password FAILURE, wrong server name (domain_suffix_match) FAILURE. ROK OS policies Network › Company Wi-Fi (SSID), Company wired network (802.1X), RADIUS server (certificate name + CA UNC) → `rok-policy-apply` fetches the CA with the computer account → `rok-gpo-network` (user, at sign-in) creates per-user NetworkManager profiles (PEAP/MSCHAPv2, identity = user, ca-cert + domain-suffix-match, password asked once, stored in KWallet). Without a CA + server name no profile is made (no password to unknown servers).
- **GPO Windows programs, end to end (VM 111, image 3339cc7 + fixes):** join from the image, first `rok-gpupdate` 1 min later applied Calculator / 7-Zip copy / SSH / antivirus / USB / Wi-Fi; domain user maria signed in to Plasma (plasmalogin autologin) and the user units installed 7-Zip on a brand-new Windows folder (Start menu "7-Zip File Manager"), once. Success is read from msiexec's own log (`/l*v` inside the Windows folder, which the sandbox shows; Windows writes UTF-16 "Installation completed successfully", Wine plain "INSTALL. Return value 1."). Two runs at most, `flock` against the sign-in + list-watcher race. Gotcha: with `pipefail`, `grep -q` ending a pipe early makes it fail — read into a variable first.
- **Proton container:** the Steam Runtime shows only Home and a few folders; files elsewhere (company programs in /var/lib/rok/gpo, USB in /run/media) need `PRESSURE_VESSEL_FILESYSTEMS_RO`, and host `/usr` is not the container's (the ROK Dark .reg is copied into the prefix first).
- **Gotcha (test VMs):** VM 111 had a stale `/usr/local/bin/rok-run` from early tests that shadowed `/usr/bin/rok-run` (old code, unix paths to msiexec). Removed. Check `command -v` when a fixed script still misbehaves.
- Company network profiles are made only for domain accounts (not root / local users / services).

## 2026-12-15 — Remote Desktop policy, everyday apps in Welcome, night restart for updates

- **Remote Desktop (GPO):** KDE's own RDP server **KRdp** (already in Bazzite, `krdp` 6.8, LGPL) instead of xrdp. It shares the signed-in user's session (no second session, like Windows "Remote Desktop" to your own PC) and checks the user's own password through PAM (`SystemUserEnabled`, service `login`), so domain passwords work through SSSD. Policy `Remote\RemoteDesktop`: `rok-policy-apply` writes `/var/lib/rok/gpo/remote-desktop` and opens 3389/tcp (firewall state before the policy is remembered and restored); user unit `rok-gpo-rdp` (.path watches `/var/lib/rok/gpo`) makes a self-signed TLS certificate (KRdp's server does not make one by itself, only its settings page does), sets `SystemUserEnabled=true`, starts KRdp, and never restarts it while running (would drop a session). Undo stops it and sets `SystemUserEnabled=false`. Limit: the user must be signed in at the PC (the screen may be locked); admin support stays on SSH.
- **GPO timer:** `rok-gpupdate.timer` is now enabled in the image (service has `ConditionPathExists` keytab + smb.conf), so PCs joined before Group Policy shipped get it without a new join (found on the Encrypted VM).
- **Firefox optional (owner 2026-12-15):** stays in the image (offline first boot needs a browser), but Welcome can hide it per user (NoDisplay copy, like Steam). At least one browser always stays on.
- **"Apps for every day" page (owner 2026-12-15: Adobe Reader, mail client, Word and Excel):** Flathub, makers' builds: LibreOffice (on), ONLYOFFICE (off; closest to MS Office look), Microsoft 365 on the web (off; only a `.desktop` that opens microsoft365.com), Thunderbird (off), Okular (on; Adobe Acrobat Reader has no Linux build and its Windows build is unreliable under Wine), VLC (on). Okular becomes the PDF default when installed. Rokit Mail/Docs/Sheets replace or join these when the Linux build exists (PLAN phase 6).
- **Night restart (owner: "update automated, as in Windows"):** `rok-update-restart.timer` (05:00 + ≤20 min, after uupd at 04:00; **not Persistent**, so a PC never restarts when switched on). Restarts only if an update is staged, the switch is on (default on, Updates window), on mains power, no remote session, every user session locked or idle, the root disk does not need a password at start (LUKS without TPM token is skipped), and with `--check-inhibitors=yes`. Unsaved work in a locked session is lost, as on Windows; the switch text says so.
- **Automatic updates off for good (owner 2026-12-15):** Updates › "Turn off" (confirmation dialog with the security warning) writes `/etc/rok/updates-off`; `rok-updates-allowed` (ExecCondition of uupd.service) then skips every daily run. "Check now" (uupd-manual.service) still works; "Turn on" removes the file and any pause. `rok-selftest` warns while it is off.
- **polkit:** `rok-security-helper domain status` joins `status` as the only commands allowed without a password (active local session). Before, "Work or school" asked for an admin password just to show its page and the dialog could stay hidden behind the window (looked like endless loading).

## 2026-12-15 — Rokit Suite built into the image (PLAN phase 6, first part)

- **Package:** `Rokit-<version>-1.x86_64.rpm` built from the Rokit repo in a `fedora:45` container on the build VM (`pnpm tauri build --bundles rpm`, `createUpdaterArtifacts=false`): no updater signing key and no Google OAuth client in the image (everything in the image is public; Gmail works with an app password). Depends only on GTK 3 + WebKitGTK 4.1, already in Bazzite. ~17 MB package, ~35 MB installed.
- **How it gets in:** `vendor/rpms/` (rpms gitignored, copied before a build), `COPY vendor /vendor` in the Containerfile, `build_files/42-rokit.sh` installs it. No package → the image builds without Rokit and drops our menu entries.
- **Start menu:** the package's single "Rokit" entry is hidden; ROK OS ships **Rokit Mail / Rokit Docs / Rokit Sheets** (`ro.rokit.*.desktop`, `rokit-desktop --app=<app> %F`, same window class). New in Rokit for this: `--app=` and opening the file it was started with (.docx → Docs, .xlsx/.xlsm/.csv → Sheets).
- **Default apps** (owner 2026-12-12 wish): .docx → Rokit Docs, .xlsx/.xlsm/.csv → Rokit Sheets, mailto → Rokit Mail, in `/etc/xdg/mimeapps.list`. LibreOffice/ONLYOFFICE (Welcome) stay in "Open with". Revisit if Rokit Docs/Sheets miss features people need (tables across pages, footnotes, charts — Rokit todo A/B).
- **Updates:** Rokit's updater is off when its binary runs from `/usr` (`updates::os_managed`); Settings › About shows "Updates come with your operating system".
- **Locale:** Rokit Sheets reads the short date on Linux from the "Formats" region (KDE `plasma-localerc` LC_TIME, else LC_ALL/LC_TIME/LANG) via glibc `nl_langinfo_l(D_FMT)` (ro_RO → dd.MM.yyyy), instead of Windows' GetLocaleInfoEx.

## 2026-12-15 — Rokit Suite removed from the image; ROK Glass look

- **Rokit Suite is out of the image.** The owner said it should not have been added.
  - Removed: `build_files/42-rokit.sh`, `ro.rokit.*.desktop`, `vendor/`, the `COPY vendor` line, the rok-selftest line and `tools/rokit-linux-build.sh`.
  - The Rokit Linux build stays in the Rokit repo.
- **The look rule changed** (CLAUDE.md). The owner now wants the desktop "as close to Windows as possible, without copyright, more futuristic". This replaces the 2026-12-13 "familiar, not a copy" rule.
  - Layout, behaviour and shapes may follow Windows 11.
  - Still banned: Microsoft artwork, logos, the Start logo, Segoe, Fluent icons, wallpapers and sounds.
  - Everything new is drawn by `artwork/theme.py` (GPL-3.0).
- **Plasma style: `default` (Breeze) → `rok`** (`/etc/xdg/plasmarc`, look-and-feel defaults).
  - It only provides the panel, dialog, tooltip and taskbar-button SVGs. Everything else falls back to Breeze.
  - The colours follow the colour scheme.
  - KSvg needs `hint-stretch-borders`, otherwise the edge gradients are tiled into dashes.
- **Window decoration: Breeze → Aurorae `__aurorae__svg__ROK-Dark`** (`/etc/xdg/kwinrc`, defaults). Buttons: `ButtonsOnLeft=M`, `ButtonsOnRight=IAX`.
  - Aurorae runs on QML, so it is a little heavier than Breeze, which is C++. We accept that for the Windows-style buttons.
  - The bottom corners are square, because Aurorae cannot round the client.
  - The shadows are PNGs embedded at 2x.
- **Taskbar template**: our overlay replaces Plasma's `org.kde.plasma.desktop.defaultPanel/contents/layout.js`. 25-desktop.sh now only checks that it is there. The pager is gone.
- **Blur and contrast** are switched on explicitly in `/etc/xdg/kwinrc` (BlurStrength 10, NoiseStrength 2).
- **The Bazzite terminal banner is removed** (`/etc/profile.d/user-motd.sh`, which printed "Welcome to Bazzite" and Bazzite's links).
- **Existing users** keep `~/.config/kdedefaults/` from their first login. That copy took the decoration and Plasma style from the old Global Theme and comes first in `XDG_CONFIG_DIRS`, so after an update they still had Breeze. New: `/usr/libexec/rok/rok-look-update`, autostarted once per look version (marker `~/.local/state/rok/look-version`).
  - It rewrites only kdedefaults, so the user's own choices win.
  - It replaces the taskbar only if it still has exactly the old default widgets, and keeps the user's pinned apps.
  - Users on another Global Theme are skipped.

## 2026-12-15 — Image builds move to the owner's PC (WSL2)

- The owner asked for builds on his PC (Ryzen 5 7600X, 12 threads, 32 GB, NVMe), because it is much faster than the Proxmox build VM 110 (6 vCPU, 11 GB). He also wanted to stop Proxmox for a while.
- `tools/pc-build.sh` runs in WSL2 `FedoraLinux-45` as root and builds in `/root/OS` (Linux filesystem).
  - It commits to the local history. The first run takes it over from VM 110 (copy in `Downloads/OS-git-backup`).
  - It pushes to a local registry container `registry` on port 5000.
  - The log is `/root/build.log`.
- `~/.wslconfig`: memory 24 GB, 12 processors, 8 GB swap, so podman has enough room. The rest stays free for Windows.
- While Proxmox is off, VM 111, the test AD DC (VM 112) and the old registry on 192.0.2.10 are unavailable. The Hyper-V test VMs on the PC are used instead.

## 2026-12-15 — ROK Glass inside apps (Kvantum), ROK Start, Appearance

- **Application style: Breeze → Kvantum** (`kvantum` from the Fedora repos, GPL-3.0, about 2 MB, no background service).
  - Our themes ROKGlassDark and ROKGlass are generated by `artwork/kvantum.py`. They use our own shapes; only the .kvconfig key structure follows Kvantum's format.
  - `widgetStyle=kvantum` is set in `/etc/xdg/kdeglobals` and in the look-and-feel defaults.
  - Kvantum reads only the user's `~/.config/Kvantum/kvantum.kvconfig`. New users get it from `/etc/skel`; existing users get it from rok-look-update v3.
  - Kvantum paints its own palette from the .kvconfig colours, which are the palette.json colours.
  - The toolbar uses the header colour, so it joins the title bar (Aurorae) into one surface.
- **Corner outlines are filled 1 px ring segments, not strokes.** A stroke extends half a pixel outside its piece, so KSvg/Kvantum misplaced the pieces and left brighter seams in the corners of translucent popups. Fixed in both generators.
- **Start menu: Kickoff → ROK Start** (`/usr/share/plasma/plasmoids/org.rokos.start`, QML).
  - It uses Plasma's private kicker models (RootModel, RunnerModel, RecentUsageModel, SystemModel, KAStats favourites), so pins and search behave like in Kickoff.
  - `X-Plasma-Provides: org.kde.plasma.launchermenu` makes the Meta key open it.
  - Kickoff stays installed.
  - Risk: the kicker models are private Plasma API. On a Plasma upgrade, check the menu with a screenshot (TESTING 3o).
- **Pinned defaults** (`kicker-extra-favoritesrc`) gain Text Editor, Screenshot, Task Manager, Appearance, Device Security and Welcome.
- **`rok-look-apply dark|light`** switches the colour scheme, Papirus, Aurorae, Kvantum and GTK `color-scheme` in one go. It does not override a widget style the user chose. It is used by Welcome and by the new app "Appearance".
- **rok-look-update v3** adds Kvantum to kdedefaults. It also moves the ROK Glass 1 taskbar (Kickoff) to ROK Start when the taskbar is untouched.

## 2026-12-15 — Lock and login screen in ROK Glass

- **The lock screen comes from the desktop shell package** (`/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen`, plasma-workspace), not from the Global Theme. Plasma 6's kscreenlocker loads the ShellPackage; a lockscreen folder in our look-and-feel package is ignored.
  - We keep Plasma's files and only patch them at build time (25-desktop.sh §7): `Clock {` → `RokClock {` (our file from the overlay).
  - The patch also adds a TEST-ONLY hook: `kscreenlockerrc [Greeter][LnF][General] rokTestShowPrompt=true` shows the password prompt after 1 s, so it can be screenshotted without key presses.
  - The build fails loudly if a patch stops matching after a Plasma update.
- **Login screen** (Plasma Login 6.8): the greeter's QML is compiled into `plasma-login-greeter`, so we cannot change its layout. It already uses our wallpaper, colours, Inter and the Plasma style `rok`, which now has `widgets/lineedit.svg`.

## 2026-12-16 — ROK sounds, square caption buttons in our GTK apps

- **Sound theme: Ocean → rok** (`/etc/xdg/kdeglobals [Sounds] Theme=rok`; GTK apps via `zz1-rok-sounds.gschema.override`, schemas compiled in 25-desktop.sh §8).
  - All 28 sounds are made by `artwork/sounds.py` from sine partials, a pad and a small reverb: our own work, GPL-3.0 like the repo. No Microsoft or other OS sounds.
  - `Inherits=ocean,freedesktop`, so an event we do not cover still plays something.
  - About 0.5 MB of .oga files (oggenc -q 5).
- **Startup sound on** (`/etc/xdg/plasma_workspace.notifyrc [Event/startkde] Action=Sound`). Plasma ships it off; Windows plays one. Users turn it off in System Settings > Notifications. Logout stays off.
- **Our GTK apps (Welcome, Appearance, Device Security, Versions) load `/usr/share/rok/gtk/titlebar.css`** at application priority + 10: 32 px title bar, square 46×32 buttons, rose Close on hover, like the Aurorae borders. Not made system-wide: `~/.config/gtk-4.0/gtk.css` belongs to Plasma's GTK sync, and Flatpak apps would not see it anyway.
- **Taskbar: full width, Start on the left** (owner 2026-12-16, after trying centred, then compact "fit content": centred wastes space, compact looks odd under a maximised window). Start and apps on the left, the task manager fills the free width, weather next to the tray. `panel.lengthMode = "fill"` is set explicitly because new panels here default to "fit content" (after a plasmashell restart the bar shrank to the middle). rok-look-update v4 moves the untouched centred ROK Glass 2 bar.
- **Resources after ROK Glass + sounds** (Hyper-V VM, 6 vCPU, image b29b49b, 4 min after autologin): **1226 MiB used** (before ROK Glass on this VM: 1254–1275 MiB) = −24 % vs Fedora 45 (1608 MiB), −27 % vs CachyOS (1679 MiB). CPU idle 99.9 %. Kvantum, Aurorae and the sound theme add no process; sounds are only files played on events.

## 2026-12-16 — Round 3: trims and hardening (owner: "optimise to the bone, best possible security")

Measured first on the Hyper-V VM (image b29b49b, 1226 MiB idle). Removing rarely used tray applets (vault, dwell clicker, input method, Caps Lock) made no measurable difference to plasmashell (466 → 542 MB after a restart, i.e. noise), so the tray stays as it is.

- **Services off** (`35-services.sh`, presets):
  - `ds-inhibit` (Bazzite/Valve, PlayStation touchpad helper, ~20 MB as root on every PC) → started by udev only when a Sony controller (vendor 054c, USB or Bluetooth) appears (`70-rok-ds-inhibit.rules`);
  - `systemd-homed` + `-activate` (~8 MB; portable homes, unused; one login path less);
  - `nfs-client.target` (rpc.gssd + gssproxy, ~13 MB; an NFS mount still starts what it needs).
- **KDE background modules off** (`/etc/xdg/kded5rc` — first written as kded6rc, which KF6 ignores: fixed in round 4; each user can turn them on in Settings > Background Services): donation message, Plasma Browser Integration reminder + Flatpak integrator, **WPAD proxy detection (security: WPAD hijacking)**, global menu, Baloo search module, online accounts, Plasma Vaults, automatic Global Theme switching.
- **LLMNR off** (`/usr/lib/systemd/resolved.conf.d/60-rok-security.conf`): LLMNR poisoning collects login hashes on shared networks; Windows security baselines disable it too. mDNS (Avahi) stays for printers and `.local`.
- **Kernel hardening** (`/usr/lib/sysctl.d/61-rok-security.conf`): `kernel.yama.ptrace_scope` 0 → 1 (Ubuntu's default; Bazzite/Fedora ship 0), `kptr_restrict` 0 → 1, `kexec_load_disabled` 1, `dev.tty.ldisc_autoload` 0, `fs.suid_dumpable` 2 → 0, `fs.protected_fifos/regular` 1 → 2, ICMP redirects neither accepted nor sent, `tcp_rfc1337` 1. To watch on real hardware: ptrace_scope 1 with game anti-cheat and overlays under Proton (Ubuntu runs this way).
- Kept: cups (already socket-activated by Fedora), avahi (printers), kaccess, foreground booster, tuned.

## 2026-12-16 — No browser comes with the system

- Owner: "do not force Mozilla on people; the person installing picks the browser at the start, and only then it is installed". Replaces the Firefox preinstall of 2026-12-13: `rok.preinstall` and `rok-flatpak-preinstall.service` are removed.
- Welcome > Browser: Firefox, Chrome, Brave, Edge, **none switched on**. Next stays disabled until at least one is chosen ("Pick at least one browser to go on."). The "Default browser" choice shows only with two or more. `rok-install-apps` installs Firefox like the others (Flathub, per user).
- Machines that already have Firefox keep it (nothing is removed on update). The taskbar/Start pin `preferred://browser` follows whichever browser is the default.

## 2026-12-16 — Weather fixes

- **"?" and "null" in the weather tooltip** (owner, Bucharest): BBC's observation for Bucharest has a temperature but `weatherType`/`weatherTypeText` are null. The widget now takes the temperature from the station and the type from the forecast for the current hour when the station has none.
- **"Detect my location" put the owner in Sinaia**: without Wi-Fi, GeoClue only has the internet provider's IP location (accuracy tens of km). When the accuracy is worse than 5 km, Welcome now picks nothing: it lists the nearby places under "Approximate location" ("found from your internet connection, so it can be 50 km or more away") and the user chooses or types the city.


## 2026-12-16 — Security bug: world-writable files in PC builds (fixed)

- Found in the Hyper-V VM journal ("Configuration file … is marked world-writable"): since builds moved to the PC (2026-12-15), `tools/pc-build.sh` copied the repo from the Windows drive (`/mnt/c`), where every file is 0777. The image then had 19 world-writable files and 3 folders in `/etc` (e.g. `/etc/xdg/autostart/rok-look-update.desktop`, `/etc/xdg/kdeglobals`) and 174 in `/usr` (read-only at run time). In `/etc` any local user could have changed an autostart that runs for every user. Only the test VM ever ran these images; nothing was released.
- Fix: `pc-build.sh` sets normal modes after copying (folders 0755, files 0644, files starting with `#!` 0755), like a Linux git checkout. `99-cleanup.sh` now **fails the build** if any non-sticky world-writable file or folder is left in `/usr` or `/etc`.
- Verified with image b89fb7e: "99-cleanup: no world-writable files"; after `bootc upgrade` the VM's `/etc` has 0 such files (the /etc merge replaced the unchanged ones).
- Also from today's measurements: `kwalletd6` (~60 MB, KWallet API used for Wi-Fi and app passwords) normally starts at login (boots -5 … -2 and 0); the 1226 MiB of image b29b49b was measured in a boot where it had not started, so it was ~50 MB too low. A stray local `waydroid-container` enablement on this VM (not in the image, which has it disabled) was removed.

## 2026-12-16 — Taskbar on the screen edge; final resources of the day

- **Not floating by default** (owner: "the bar is not on the bottom edge; leave that option to the user"): `panel.floating = false`; floating stays in Edit Mode > Floating. rok-look-update v5 replaces the untouched ROK Glass 3 bar (Start left, floating) and now also **keeps the weather city** (placeId, placeName, °F) besides the pinned apps; before this fix the replaced bar showed "Weather" with no city.
- **Idle RAM, image b89fb7e** (Hyper-V VM, 6 vCPU, 4 min after autologin, kwalletd6 running as in a normal login): **1204–1206 MiB** (three samples). Same conditions before round 3 (b29b49b without kwalletd6 1226 + ~60 MB kwalletd6 ≈ 1276; acb7890 with a stray waydroid 1246): about **−50 to −70 MB**. vs Fedora 45 (1608 MiB): **−25 %**; vs CachyOS (1679 MiB): **−28 %**. CPU idle 99.9 %.

## 2026-12-16 — Round 4 (owner: "language does not interest me, Romanian even less"; "optimise how much it uses")

- **Bug found: `/etc/xdg/kded6rc` was ignored.** KDE Frameworks 6 still reads `kded5rc` (UTF-16 strings in `/usr/bin/kded6` and `kcm_kded.so`), so none of round 3's module switches worked — including **WPAD off (security)**. Renamed to `/etc/xdg/kded5rc`; checked on the VM after restarting kded: donation message, browser-integration reminder and Flatpak integrator, WPAD, global menu, Baloo module, online accounts, theme auto-switcher and printer notifications are no longer loaded; kded6 92 → 82 MB. Plasma Vaults' module still loads (its tray icon asks for it). `rok-selftest` now warns if WPAD is loaded.
- **Printer notifications off** (`[Module-printmanager]` in kded5rc): the module subscribed to CUPS at every login, which kept cupsd and its D-Bus notifiers (as user `lp`) running, ~30 MB, on PCs with no printer. Printing and Settings > Printers still work; only the "printer added / job done" pop-ups are gone. Old subscriptions saved in `/etc/cups/subscriptions.conf` run out on their own.
- **Languages (disk, `30-english.sh`):** Asian input methods removed (ibus-libpinyin, -anthy, -hangul, -m17n, -typing-booster; ibus itself stays for Plasma), duplicate CJK fonts removed (static Noto Sans CJK, serif and mono CJK; the variable Noto Sans CJK stays so Chinese/Japanese/Korean text still shows on web pages and in Steam: `fc-list :lang=zh` = 25), non-English OCR data removed, and `locale-archive.real` deleted (a second full copy of all regional formats, only used to rebuild the archive during an in-place glibc-all-langpacks update, which never happens on an image). On the VM: `/usr/share/fonts` 458 → 248 MB, `/usr/lib/locale` 446 → 223 MB. The files stay in Bazzite's base layers, so downloads do not shrink, only the installed disk. Removing the other regional formats from `locale-archive` was tested: `localedef --delete-from-archive` does not make the file smaller and `build-locale-archive` is gone in Fedora 45, so they stay (no RAM cost).
- **Tried and rejected:** masking `xembedsniproxy` (28 MB): KWin starts Xwayland at login anyway, without any X11 client, so it saves only 28 MB and breaks the tray icons of Steam and Wine programs. The GTK portal (28 MB) stays: Flatpak GTK apps (Firefox, Bazaar) take their font and cursor from it.
- Idle RAM with image 37… (round 4 before the kded5rc fix): 1218–1227 MiB, i.e. unchanged within noise; to measure again with the kded5rc image.
- **Final round 4 measurement** (image fad438f, Hyper-V VM, 4 min after autologin, kwalletd6 running): **1194–1198 MiB** after the stale KDE printer subscriptions on this VM (saved in `/etc/cups/subscriptions.conf` before the module was turned off; leases had expired but cupsd kept them and their 4 notifier processes) were removed by hand. No released machine has them, so no cleanup is shipped. vs Fedora 45 (1608 MiB) **−26 %**, vs CachyOS (1679 MiB) **−29 %**. cupsd itself is still started at boot (~12 MB) and stays: it is the print server.

## 2026-12-16 — Installer ISO (phase 7), built on the owner's PC

- **Tool: Titanoboa's method** (github.com/ublue-os/titanoboa, Apache-2.0; what Bazzite uses for its live ISOs), because bootc-image-builder and Fedora's image-builder both failed for our image (2026-12-14). `iso/Containerfile` + `iso/src/build.sh` turn our image into the live environment; `tools/build-iso.sh` copies it, adds the image to install into the live system's container storage (offline install, no download during setup), makes the squashfs (zstd 19) and a UEFI ISO (xorriso, layout from Titanoboa's `build_iso.sh`).
- **Live session:** Fedora's own signed kernel (live only), so the ISO boots with Secure Boot on before the Universal Blue key is trusted; installed PCs keep Bazzite's kernel (CLAUDE.md rule). Anaconda Web UI (runs in a Firefox window *inside the live session only*; the installed PC gets no browser until the user picks one in Welcome). A "Welcome to ROK OS" dialog offers Install / Try it first; an "Install ROK OS" icon on the live desktop. Welcome, updates, snapshots, Steam and Lutris are off in the live session; the screen does not lock.
- **Installer profile** (`/etc/anaconda/profile.d/rok.conf`): Btrfs with zstd:1, separate /home, root password and network pages hidden, **no geolocation** (it would send the IP to a lookup service). BitLocker warning before partitioning (from Bazzite's kickstart). After install: `bootc switch --mutate-in-place` to the online image (`ghcr.io/rok-it/rok-os:testing` until 1.0), so updates do not come from the ISO copy.
- **Secure Boot at install:** if Secure Boot is on, the Universal Blue key is queued with mokutil (password `universalblue`, as Bazzite) and a dialog explains the blue MOK screen step by step.
- **Test ISO** (`rok-os-TEST.iso`, never shared): same squashfs plus `rok-autoinstall.ks` on the disc and a default GRUB entry with `rok.autoinstall`; `rok-live-autoinstall.service` (inert without both) runs Anaconda with that kickstart: erase the first disk, user `tester`, ssh for the build key, updates from the local registry. Refuses to run twice (a `bazzite_xboot` partition exists). This is how the install is tested without injecting any input.
- Hyper-V test VM: `tools/hyperv-iso-vm.ps1` (Administrator once): Gen 2, TPM, 12 GB, nested virtualisation (for the Windows Environment), empty 96 GB disk, Secure Boot off for the automatic test, `-SecureBoot On` for the real MOK path.

## 2026-12-16 — Windows Environment (phase 8, level 2)

- **Base: dockur/windows** (MIT, github.com/dockur/windows, image `docker.io/dockurr/windows:6.06`, pinned): a container with QEMU/KVM that downloads Windows from Microsoft (MIDO) on the user's PC and installs it unattended; RDP on. Pulled on the user's PC when they press Set up; nothing from Microsoft or dockur is in the ROK image.
- **Not WinBoat** (MIT, Electron app: an extra ~300 MB browser runtime in RAM while it runs, its own UI that does not match ROK, USB not working with Podman in 0.9) and **not WinApps** (shell scripts + its own install flow). We need only the glue: `rok-winenv` (backend, bash) + `rok-windows-env` (GTK window, ROK style), ~600 lines, same approach as both (dockur + FreeRDP 3 RemoteApp).
- **Security choices:** rootless podman in the user's account; RDP 3389 and the setup viewer 8006 bound to **127.0.0.1 only**; random 24-character password per user in a 0600 file, passed to FreeRDP through the environment (`/args-from:env:`), never on the command line (other users can read argv); Windows sees only Documents, Downloads and Desktop (not the whole home, like rok-run's sandbox); USB devices only when the user switches them on; Defender stays on; diagnostic data set to the minimum the edition allows.
- **Editions:** Windows 11 Pro (default) or 11 LTSC. Home is not offered: it cannot serve RemoteApp. The user enters their own key (optional at setup; dockur's `KEY`).
- **RemoteApp:** `C:\OEM\install.bat` (our file, runs once at the end of setup) allows unlisted RemoteApp programs, turns off sleep, and adds a sign-in task (`rok-apps.ps1`) that writes the Start-menu programs and their icons to the shared folder; `rok-winenv sync-apps` turns them into ROK Start-menu entries (`~/.local/share/applications/rok-winenv/`).
- **Resources:** RAM chosen at setup (4/6/8 GB, at most half of the PC), 2 CPU cores, 64 GB sparse disk. Used only while running: `rok-winenv-idle.timer` (user) stops Windows 15 minutes after the last Windows window closes ("N GB of memory is free again"); opening a Windows program starts it again.
- **e-signature tokens:** `70-rok-esign-tokens.rules` gives the signed-in user access (uaccess) to SafeNet/Thales, Gemalto, Feitian, Bit4id, Watchdata tokens and ACS/Identiv readers, needed by rootless QEMU; the user switches each device on in the window (QEMU `usb-host` by vendor:product).
- Not yet: snapshot before each install, hibernate instead of stop, opening an .exe from rok-run's "not compatible" screen in the Windows Environment. Testing needs nested virtualisation in the Hyper-V VM (`hyperv-iso-vm.ps1` turns it on) and, for tokens, Alex's real token.

## 2026-12-16 — Fixes from the 31-program test (VM)

- **Virus protection repair at boot:** the test VM had mode "On demand" saved (`/etc/rok/antivirus`, `antivirus-on`) but `rok-clamd.socket` not enabled, so every check said "scanner not ready" (cause not recoverable from the journal). New `rok-av-ensure.service` (system, enabled, `ConditionPathExists=/etc/rok/antivirus-on`): if the saved mode is on and the socket is not enabled, it re-runs `rok-security-helper antivirus <mode>`. `rok-clamd.service` now also starts with `main.cld` (freshclam may store either form).
- **No Windows logo on .exe files:** Papirus links `application-x-ms-dos-executable` (and others) to `distributor-logo-windows.svg` / `windows95.svg`. `27-icons.sh` relinks every mimetypes symlink pointing there to `application-x-executable.svg` (build fails if none is found, so a Papirus layout change is noticed). rok-run's fallback icon is `application-x-executable` too.
- **rok-run Start-menu import:**
  - one entry per shortcut: the same `.lnk` in ProgramData and AppData (all users + you) is kept once (ProgramData first, keyed by the path under `Start Menu/`); `Programs/StartUp/` links (autostart) are skipped; older duplicates are removed.
  - icons: only the first icon group of the `.exe` (what Windows shows; Firefox's later groups are PDF/HTML file icons); Pillow reads the icon first (icotool rejects some, e.g. Firefox and Zoom: "incorrect total size of bitmap"), icotool as fallback; the target path is read even when the next string follows without a separator (LibreOffice), and found regardless of letter case (TOTALCMD64.EXE).
  - installers that start their program at the end and wait for it (TeamViewer, ShareX, Greenshot): Start-menu entries are added every 30 s while the installer runs.
- **Adobe Acrobat Reader and Foxit → level 2.** Both installers exit with code 67 under GE-Proton 11-19: Reader 26.003 64-bit and 32-bit (`AcroRdrDC2600322210_en_US.exe`) — Windows Installer stops right after `RegisterProperties_Rollback` (Adobe custom action); Foxit 2026.2 copies only its WebView folder (needs Microsoft WebView2). Older Reader XI would install but has had no security updates since 2017 (priority 1: security), so ANAF XFA forms go to the Windows Environment.

## 2026-12-16 — Name and domain check (no OSIM, owner decision)

Checked 2026-12-16 (RDAP for .com/.org, whois.rotld.ro for .ro). Free: **rokos.ro**, rok-os.ro, rokitos.ro, rokit-os.ro, rok-os.com, rokit-os.com. Taken: rokos.com, rokos.org, rokitos.com. The owner already has rokit.ro, so `os.rokit.ro` costs nothing. Buying a domain needs the owner's approval; the final name stays in `build_files/branding.env`.

## 2026-12-16 — Wine 12 for applications (test result, change pending)

- **Finding:** with GE-Proton 11-19 (latest), Telegram (`mscms.WcsCreateIccProfile`) and Zoom (`KERNEL32.SetThreadpoolTimerEx`) abort on unimplemented functions. Upstream Wine has both (`dlls/mscms/mscms.spec`, `dlls/kernel32/kernel32.spec` on master, 12.0-rc2).
- **Test (VM, upstream Wine 12.0-rc2, Kron4ek build, plain prefix, test only):** Telegram, Zoom, Git Bash, Foxit Reader and Paint.NET start with a window on screen. Paint.NET's setup .exe refuses ("files modified or damaged": signature check under Wine), but its `winmsi` MSI installs and runs. Adobe Reader 26.003 still fails (exit 67).
- **Plan:** `rok-run` uses Fedora's `wine` package (11.23 in F44/F45, signed and updated by Fedora) for applications; Proton stays for games (Steam, umu). This is pending a re-test with 11.23 and a security review of the change. Third-party Wine builds will not be shipped.
- **VPN:** added `plasma-nm-l2tp` and `NetworkManager-l2tp` (L2TP/IPsec, used by UniFi gateways). `ipsec.service` stays disabled and only starts while such a VPN is connected. Fortinet SSL VPN already works through `plasma-nm-openconnect` (protocol "Fortinet SSL VPN"), so `NetworkManager-fortisslvpn` (no Plasma 6 UI) is not added.

## 2026-12-16 — rok-run: Fedora Wine runtime and one shared Windows session

- **Runtime:** `ROK_WINE_RUNTIME=wine` (default when `/usr/bin/wine` exists) uses Fedora's Wine 11.23 (Staging, WoW64 build: 32-bit programs need no i686 libraries). Packages to ship: `wine-core wine-cms wine-pulseaudio wine-mono mingw32-wine-gecko mingw64-wine-gecko` (~2 GB on disk, nothing runs in the background). `wine-cms` is required: Telegram/Qt 6 needs `mscms`. `winemenubuilder` is off (rok-run makes the menu entries). Wine's link from the Windows desktop to `~/Desktop` is replaced by a real folder, so installers do not drop raw `.lnk` files next to our icons. Proton stays as the fallback (`ROK_WINE_RUNTIME=proton`) and for games (Steam).
- **Shared session (fixes a data-loss bug that also exists with Proton):** each `rok-run` used to get its own bubblewrap sandbox, with its own PID namespace and `/tmp`. Two programs open at once therefore ran two Wine servers on one Windows folder, and the last one to close overwrote the other's registry. Now the first program starts one detached session sandbox (`rok-run --session-start` → `--session-serve`, `wineserver -p30`). Later programs join it through a FIFO in the Windows folder. The session ends 30 s after the last program closes, then imports shortcuts once more (installers that finish after their window closed). A file in a Home folder the session cannot see still gets its own sandbox, which shows that folder read-only.
- Status (2026-12-17, VM): works. Notepad++ and 7-Zip install through the session; with both open there is 1 Wine server; the session ends by itself after they close, also when the waiting rok-run is killed. Two bugs fixed on the way: the session inherited the start lock (later programs waited forever), and a blocking exit-code write kept the session alive. Fedora Wine 11.23 re-test: Telegram, Zoom and Foxit start (as with Wine 12); Git Bash, Paint.NET and Slack still to check.

## 2026-12-17 — Ctrl+Alt+Del shortcut written per user at sign-in
- `/etc/xdg/kglobalshortcutsrc` alone does not work: kglobalaccel (inside KWin) writes ksmserver's own default `Log Out=Ctrl+Alt+Del` into a new user's `~/.config/kglobalshortcutsrc` and ignores the system file. Found with the AD user `alex` (fresh home); `tester` had the same state.
- Fix: `/etc/xdg/plasma-workspace/env/rok-shortcuts.sh` (sourced by startplasma before KWin) sets `[ksmserver] Log Out=none,…` and `[services][org.rokos.SecurityScreen.desktop] _launch=Ctrl+Alt+Del` with kwriteconfig6, once: the `[services]` entry is the marker, so a user's later change is kept. The Leave dialog keeps its other shortcuts.

## 2026-12-17 — Ctrl+Alt+Del "Change a password": exact reason for AD refusals
- AD (Windows and Samba) answers every refused change with one generic text ("Password change rejected … minimum password age …"); Windows itself shows a generic "length, complexity, or history" message.
- `rok-security-screen` now reads the Default Domain Policy (`minPwdLength`, `pwdProperties` complexity bit, `minPwdAge`, `pwdHistoryLength`) and the user's `pwdLastSet` with `net ads search --use-kerberos=required` (the user's own ticket from sssd/KCM; no password, nothing stored) and names the reason: changed too recently (with the next allowed time), too short, too simple (AD rule: 3 of 4 character kinds), contains the user name, else history. Local accounts / no domain reachable: generic text with the usual rules.
- Limit: fine-grained password policies (PSOs) are not read; the generic history line is then a best guess.

## 2026-12-17 — rok-install: one Install window for downloaded Linux programs
- Owner: Linux installers must work like Windows ones (double-click, Install, icon on the desktop).
- `rok-install` (GTK4/libadwaita, `/usr/bin/rok-install`, `org.rokos.Install.desktop`) is the default for `.AppImage`, `.rpm`, `.deb` (`/etc/xdg/mimeapps.list`, 40-windows.sh). `.flatpakref` too (owner 2026-12-17: every installer must be the same Next/Finish window, replacing Bazaar as its default): `flatpak install --from`; administrators (wheel) install system-wide with no password (flatpak's own polkit rule, runtimes shared with Software), standard/domain users with `--user`; the real name comes from the Flathub catalogue (Flathub's files say "org.gnome.Mines from flathub"); a non-Flathub source shows a warning; already-installed apps show Open. `.flatpak` bundles are not handled (their app id cannot be read before installing). Shell scripts keep opening in the editor; "Install a Program" is listed under Open with and runs them in Konsole after a warning.
- AppImage → `~/Applications`, menu entry + icon (from `.DirIcon`, following its symlink) + desktop icon (mode 0755 = trusted in KDE). Bazzite already ships libfuse2.
- rpm → Distrobox container `rok-fedora` (fedora-toolbox:<host VERSION_ID>), deb → `rok-ubuntu` (ubuntu-toolbox:24.04), created on first use; package's `/usr/share/applications/*.desktop` exported with `distrobox-export --app`. The host is never layered (atomic, updates never break). The box sees the home folder, not the system.
- Metadata without running anything: `rpm -qp`; .deb read in Python (ar + control.tar.*, zst supported by Python 3.14 tarfile).
- Flathub first: the local Flathub catalogue (`/var/lib/flatpak/appstream/flathub/<arch>/active/appstream.xml`) is parsed directly, matching the package's desktop id or name. `flatpak search` was dropped: as a standard (domain) user it asked for an admin password to refresh the catalogue.
- Each install is recorded in `~/.local/share/rok/linux-apps/<id>.json`; opening the same file again offers Open / Remove; `rok-install --remove <id>`.
- `.dmg` (Mac) also opens `rok-install`: it explains that Mac programs do not run on ROK OS (nor on Windows) and offers the same app from Software when the catalogue has it (e.g. Spotify.dmg → com.spotify.Client). Before, .dmg had no handler at all.

## 2026-12-17 — Sub-UID ranges for domain users (rootless containers)
- AD (sssd) users never pass through useradd, so they had no `/etc/subuid`/`/etc/subgid` entry: rootless Podman fell back to a single mapping and the Fedora toolbox image failed to unpack ("no subuid ranges found for user alex"). Distrobox app boxes (rok-install .rpm/.deb) therefore failed for domain users.
- Fix: `/usr/libexec/rok/rok-subid %i` as a privileged `ExecStartPre=+-` drop-in of `user@.service` (`/usr/lib/systemd/system/user@.service.d/rok-subid.conf`): for UID ≥ 1000 without an entry it appends 65536 IDs after the highest range in use (never below useradd's 524288), under a lock; idempotent. sssd's own subid support exists only for FreeIPA, not AD.
- Existing sessions need `podman system migrate` once (done in the VM); new sessions get the range before the user manager starts.

## 2026-12-17 — ISO build: live Firefox repo, lower memory, verified copy
- Live environment: `dnf5 install … firefox` failed after Bazzite moved openh264 to negativo17 (`fedora-multimedia`, disabled in the image): Firefox's rich dependency needs `mozilla-openh264`, so dnf wanted to drop openh264 and the gdk-pixbuf/glycin/libheif chain. `iso/src/build.sh` now passes `--enablerepo=fedora-multimedia` for that one install (live only).
- `mksquashfs … -mem 2G -processors 6`: with WSL at 12 GB, a VM and a game running, the build was killed for low memory.
- The copy from WSL to `output\` (9p) failed or came out short under memory pressure. `build-iso.sh` now checksums in WSL, drops caches, copies, compares sizes, and on failure removes the short file and prints a robocopy command (`\wsl.localhost\…`), which copied 16.9 GB in 59 s.
- rok-install steps like a Windows setup (owner 2026-12-17: "double-click, Next, Next, Finish"): option "Put an icon on the desktop" (on by default) before Install, then a Finish page with "Open <app> now" (ticked). Verified in the VM: with the switch off only the Start entry is made; Finish shows the open-now box.
- 2026-12-17 (owner: "make all Linux formats work, .sh too"): rok-install also handles
  - `.pkg.tar.zst` (Arch) → Distrobox `rok-arch` (quay.io/toolbx/arch-toolbox), `pacman -Syu` then `pacman -U`; metadata from `.PKGINFO`.
  - `.snap` → Flathub offered first; else unpacked with `unsquashfs` into `~/Applications/<name>.snap-app`, the real program taken from `meta/snap.yaml` (last command token that is a file), started with `SNAP=` and the snap's own lib dirs on `LD_LIBRARY_PATH`. No snapd. Snaps that need snapd/content snaps fail with a clear message.
  - `.tar.gz/.tar.xz/.tar.bz2/.tar.zst` → if it holds a program (folder/exe named alike, a .desktop file, or a top-level executable next to data/lib like Flutter apps) it is unpacked with tarfile's `data` filter into `~/Applications/<name>`; otherwise the archive opens in Ark as before (rok-install hands it over without showing a window).
  - `.flatpak` bundles → `flatpak install --bundle` (app id read from the install output). Not tested yet (no sample bundle).
  - `.sh/.run/.bin` and makeself → same Install → Finish window; the script runs in Konsole (`--nofork`, it may ask questions); `.desktop` files it adds are recorded and put on the desktop. `application/x-shellscript` now opens rok-install (owner's choice; "Open with" still lists the editor).
  - Before finishing, `ldd` must find every library of an unpacked program (archive/snap); otherwise the folder is removed and the user is told to use Software/AppImage/Flatpak.
- `libayatana-appindicator-gtk3` (+ indicator, ido; ~0.5 MB, library only) added to the image: Ubuntu-built apps (LocalSend, Discord, …) need it for their tray icon and did not start without it.

## 2026-12-17 — Games run with Proton automatically (rok-run)
- Since 2026-12-16 rok-run used Fedora's Wine for every .exe; Wine alone draws DirectX through OpenGL (wined3d), far slower than DXVK/VKD3D, so games would run badly.
- Now: a double-clicked .exe that is a game runs with Proton (umu-launcher, GE-Proton: DXVK + VKD3D) in its own folder `~/.local/share/rok/games` (`ROK_GAMES_PREFIX`); programs stay on Wine in `~/.local/share/rok/windows`. The folders are never mixed (Proton upgrades a folder to its own Wine).
- Game check `is_game`: the import table names game libraries (XInput, DirectInput, XAudio2, X3DAudio, Bink, FMOD, PhysX, steam_api, GOG Galaxy, Epic EOS); DirectSound counts only with a DirectX/OpenGL import. Checked on Alex's PC: Wow.exe (wotlk), Freelancer, ETS2, Nioh 3, NFS Most Wanted, Revolt → game; VS Code, Discord, Chrome, Firefox, OBS, 7-Zip, Notepad → program. GOG Galaxy's client counts as a game (fine under Proton).
- GOG offline installers (version info company "GOG.com", UTF-16) install into the games folder. Files right-click → **Run as a game** (`ROK_FORCE_GAME=1`) for anything not recognised. Shortcuts inside the games folder always use Proton.
- Rejected: Fedora's `wine-dxvk` for the program folder — it switches every Wine program to DXVK, which needs Vulkan; office apps using Direct3D (Zoom, Electron) could fail on PCs/VMs without Vulkan.

## 2026-12-18 — Optimisation review: game mode, scheduler, services
- **sched_ext (scx_lavd etc.)**: stays off, as in Bazzite. Open Bazzite issue #5527 (scx_lavd 1.1.3 stalls tasks, watchdog kills, desktop freezes ~35 s). Stability first; revisit when fixed upstream.
- **GameMode**: not added (Bazzite does not ship it; it only acts when a game is started through `gamemoderun`). Instead `rok-game-boost <pid>` (new, `/usr/libexec/rok`) holds the **Performance** power profile through tuned-ppd's power-profiles D-Bus API (`HoldProfile`, TuneD `throughput-performance-bazzite`) while a game started by rok-run runs; the hold ends when the helper exits (tuned-ppd watches the caller's bus name), nothing on battery. Verified in the VM from alex's session: balanced → performance during the game → balanced after. polkit allows it for the active local session only (from an SSH shell tuned-ppd denies it, as it should).
- **Services** (104 enabled unit files): checked what actually runs in the VM. VM agents, mcelog, smartd, thermald, intel_lpmd, mdmonitor, cardwired start only on matching hardware/conditions. Kept: avahi (printer discovery), uresourced, lm_sensors (oneshot), Bazzite's dmemcg foreground booster (GPU memory priority for the focused app — helps games). Nothing worth disabling found. The ~1 GB of "plasmalogin" processes seen were the login screen of a Switch-user session (normal; it ends when that seat goes back to the user).
- **Date/time formats outside the clock** (2026-12-18): Plasma 6.8's Region settings have no custom formats (kcm_regionandlang only sets locale names); Qt/KDE apps format dates from the CLDR data of the LC_TIME region, so a custom glibc locale would not reach them. `rok-formats` therefore also sets `plasma-localerc [Formats] LC_TIME` to the region with the same short-date order and separator: `dd.MM.yyyy` → ro_RO, `dd/MM/yyyy` → en_GB, `MM/dd/yyyy` → en_US, `yyyy-MM-dd` → en_CA (others: unchanged). Takes effect at the next sign-in. Limit: long dates in Dolphin then use that region's month names (e.g. Romanian for ro_RO); the taskbar clock keeps the exact custom pattern.

## 2026-12-18 — Terminal tuned for Claude Code (owner request)
- Konsole profile ROK now uses `ROK.keytab` = Konsole's default.keytab (GPL, KDE) with one change: **Shift+Enter sends ESC+CR** (read as "new line" by Claude Code, like Alt+Enter) instead of keypad-Enter `\EOM` (which submits). `FlowControlEnabled=false` (Ctrl+S/Ctrl+Q no longer freeze the terminal). Already there: Fira Code, unlimited scrollback in the cache folder, truecolor, wl-clipboard (Ctrl+V image paste in Claude Code on Wayland), git, curl.
- Start → **Claude Code** (`org.rokos.ClaudeCode.desktop`, Development): `rok-claude-code` opens it in Konsole; the first time it asks, then runs Anthropic's official installer (`https://claude.ai/install.sh`: per-user in `~/.local/bin`, self-updating). Nothing proprietary in the image, nothing downloaded without a yes. Generic terminal icon (no third-party logo). Verified in the VM (domain user): installed 2.1.352, `claude --version` OK.
- Not added: Node.js/npm (the native installer does not need them), ripgrep (Claude Code ships its own).

## 2026-12-18 — Claude suite in Welcome; game stores on Proton
- Owner: Welcome should offer the whole Claude suite, and a key to talk to Claude at once (asked for Shift+Tab).
- **Shift+Tab is not used**: it is "previous field" in every dialog/form and switches modes in Claude Code. **Meta+C** (and **Meta+Shift+F23**, the Copilot key of new laptops) open Claude instead (`org.rokos.Claude.desktop`, `rok-claude-open`: the Claude app if installed, else Claude Code in Konsole). Written per user into `kglobalshortcutsrc [services]` by the installer, active from the next sign-in.
- Welcome → Apps → **AI assistant → Claude** (off by default): `rok-install-apps claude` = Claude Code (official installer, per user) + **Claude Desktop** (official Linux beta, Ubuntu/Debian only: Anthropic's apt repository inside the `rok-ubuntu` Distrobox box; the key is checked against the published fingerprint 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE before use; `--no-install-recommends`, so no QEMU for Cowork, which needs KVM/vhost-vsock that a container lacks). Exported to Start as "Claude", recorded for rok-install (Remove works). Verified in the VM as domain user: installed in 32 s (box existed), started (5 processes), Welcome shows it installed. Sign-in is stored through KDE Wallet (Secret Service on the session bus). Computer Use and dictation are not in the Linux beta.
- `rok-boxes-update.timer` (user, weekly, randomized, low priority, not on battery): upgrades the packages in existing app boxes (dnf / apt / pacman), so Claude Desktop and other box apps get updates.
- **Game stores** (Ubisoft, EA, Battle.net from Welcome) now install into the games folder and run with Proton (`ROK_FORCE_GAME=1` in rok-install-apps; `rok-run --import-shortcuts` follows it), so games they start (WoW from Battle.net) get DXVK/VKD3D. Before, they went to the Wine programs folder.

## 2026-12-18 — Apps & features (rok-apps)
- One list like Windows' "Apps & features" (Start, Settings category, and Start right-click): Windows programs and games (the Uninstall keys of `system.reg`/`user.reg` in the programs and games folders, incl. Wow6432Node and per-user installs; runtimes such as Wine Mono, VC++ redistributables, .NET, DirectX hidden), Linux programs (rok-install records) and Flatpak apps (once; Flatpaks installed through rok-install are listed as Linux programs). Search, size, total.
- Uninstall: Windows/games → the program's own `UninstallString` written to `drive_c/rok-uninstall.bat` and run with rok-run (games with `ROK_FORCE_GAME=1`, so Proton in the games folder); rok-run then drops the stale Start/desktop entries. Linux → `rok-install --remove`; Flatpak → `flatpak uninstall` in its scope. Confirm dialog first; documents are not touched.
- Verified in the VM (domain user): list shows Zoom (MSI), Claude (Ubuntu box), Firefox/Okular/Calculator (Flatpak); Zoom removed through its MSI uninstall string (test with /qn) → gone from the list, Start and desktop.
- 2026-12-18: owner chose to continue the Rokit Suite (Docs/Sheets editors, Mail) as its own project; ROK OS keeps the 2026-12-15 decision (Rokit not in the image).

## 2026-12-18 — Steam: Windows games work without settings (rok-steam-setup)
- Owner: "Mass Effect in Steam does not work on Linux; can the OS do this by itself?" A Windows-only game shows "not available on your platform" (no Install button) until Steam Play is on for all titles. Bazzite does not set it (checked: no `CompatToolMapping` anywhere in the image; Steam is the Fedora `steam` RPM, started through Bazzite's `/usr/bin/bazzite-steam`).
- **Bazzite file we change:** `/usr/bin/bazzite-steam` (every Steam start: menu, `steam://` links, Big Picture) gets one line after the shebang that runs `/usr/libexec/rok/rok-steam-setup` (`40-windows.sh`; the build fails if the hook or `steam.desktop → bazzite-steam` is missing).
- `rok-steam-setup` (Python, own VDF reader/writer, keeps every other key, `.rok-backup` of the user's file once): only when Steam is not running (Steam rewrites its files on exit).
  1. `config.vdf` CompatToolMapping `"0"` = `proton_experimental`, priority 75 (= Steam's own "Enable Steam Play for all other titles" switch). Steam downloads Proton Experimental itself when the first game needs it.
  2. Known games: `/usr/share/rok/compat/steam-games.tsv` (app id, Proton, launch options) → per-game mapping (priority 250) and `userdata/*/config/localconfig.vdf` LaunchOptions. Only games tested on a real PC get fixes; Mass Effect LE (1328670) and Mass Effect (17460) are pinned to Proton Experimental until Alex's test.
  - Every value is written **once** (`~/.local/state/rok/steam-setup.json`): if the user turns Steam Play off, picks another Proton or clears launch options, ROK OS does not put them back. A user's own per-game choice is never overwritten.
- Also run by `rok-install-apps steam` (Welcome). `rok-selftest`: "Steam Play".
- Verified: 13 unit tests (fresh/existing config, lowercase `valve` key, escaping, user choices kept, broken file never blocks Steam); VM "ROK OS Encrypted" as domain user alex, first Steam start ever: mapping written before Steam, Steam bootstrapped (80 s), shut down, rewrote `config.vdf` (590 lines) and **kept** the mapping; `--status` = `on (proton_experimental)`. Not yet: a game install (needs Alex's Steam sign-in, real PC).
- **Game mode for Steam games** (same day): `rok-steam-setup` starts `rok-steam-games-watch` (detached, one per user via flock, exits with Steam; `--no-watch` from rok-install-apps). Every 5 s it looks for Steam's `reaper SteamLaunch AppId=<id>` processes and runs `rok-game-boost <pid>` on each. Verified in the VM from alex's session with a fake reaper: balanced → performance while the game runs → balanced; watcher gone after `steam -shutdown`. (From an SSH shell polkit denies the hold, as designed.)
- **Anti-cheat notice** (same day): `/usr/share/rok/compat/anticheat-blocked.tsv` (8 Steam games whose anti-cheat refuses Linux, from areweanticheatyet.com, checked 2026-12-18: Rainbow Six Siege, PUBG, Destiny 2, Apex Legends, Call of Duty, Rust, Battlefield 2042 = game; GTA V = online only). When one starts, `rok-steam-games-watch` shows a notification: why it fails, that it is the game maker's choice, that bypassing gets accounts banned, play it on Windows. Nothing is blocked or changed. Verified in the VM (dbus-monitor): fake PUBG launch → 1 notice; fake Mass Effect → none. The list must be re-checked before each release.

## 2026-12-19 — Game stores checked; GOG = ROK OS's own window (rok-gog)
- Checked in the VM what each store does on its own:
  - **Heroic (Epic)** 2.22.4: first start downloads Proton-CachyOS (1.6 GB), DXVK, VKD3D, DXVK-NVAPI by itself; ships known fixes and the areweanticheatyet list. Defaults: shared prefix `~/Games/Heroic/Prefixes/shared`, esync/fsync on, `useGameMode` on. **But Bazzite has no `gamemode`**, so Heroic's game mode does nothing on ROK OS (open: cover Heroic games with ROK game mode).
  - **Minigalaxy (GOG) 1.4.1: dropped.** It hides Windows games by default (`show_windows_games` false; most GOG games are Windows-only) and runs them with plain Wine (flatpak org.winehq.Wine, no DXVK): slow 3D.
  - **Ubisoft / EA / Battle.net** (rok-run, games folder, Proton): fine; but `rok-game-boost` follows the rok-run process, so Performance is held while the launcher is open (open: boost only while a game runs).
- Owner (2026-12-19): GOG through Heroic is fine **if Heroic is never seen**: click GOG → GOG sign-in → install directly; "I have Cyberpunk 2077 on GOG and want it to work; I want to move this PC to our OS with my desktop games working".
- **`rok-gog`** (Python, GTK 4/libadwaita + WebKitGTK 6, both already in the image): GOG's own sign-in page in an ephemeral web view (the `on_login_success` redirect code is exchanged by gogdl; only the token file `~/.config/rok/gog/auth.json`, 0600, is kept); library from `embed.gog.com/account/getFilteredProducts`; Install / Play / Uninstall; covers; queue; downloads continue with the window closed.
  - Back end **gogdl 1.4.1** (Heroic's GOG downloader, **GPL-3.0**, compatible with ours): downloaded at build time from its GitHub release, SHA-256 pinned (`685d550e…`), `/usr/libexec/rok/gogdl` (Python zipapp on the system Python). `GOGDL_CONFIG_PATH=~/.config/rok/gog`.
  - Install = Heroic's steps without Heroic: `gogdl info` (size, free-space check, owned DLCs included) → `gogdl download --platform windows --with-dlcs` (progress parsed, resumable) → `gogdl redist` for ISI + all installed games' dependencies into `~/Games/GOG/.redist` → setup like Heroic's `setup()`: script interpreter (`/VERYSILENT /DIR= /ProductId= /supportDir= …`) or temp_executable / v1 support commands, then each dependency's executable (VC++, DirectX, PhysX via msiexec) — all through `rok-run` in the games prefix (Proton). Start-menu + desktop entry `rok-gog --play <id>`.
  - Play = `gogdl launch <path> <id> --platform windows --wine /usr/bin/rok-run` with `ROK_FORCE_GAME=1` (Proton, sandbox, game mode), `ROK_GAMEID=<umu id from umu.openwinecomponents.org>` + `ROK_STORE=gog` so umu-protonfixes applies that game's fixes (as Heroic does).
  - Everything Windows must see is under `~/Games/GOG` (the rok-run sandbox shows `~/Games`).
- `rok-run` new knobs: `ROK_KEEP_CWD` (start in the caller's folder = the game's working folder), `ROK_NO_IMPORT` (no Start entries copied from Windows shortcuts), `ROK_STORE` (umu STORE).
- Welcome → Gaming → GOG now shows `org.rokos.GOG` (in the image, hidden until chosen); no download at that point.
- Verified (VM, domain user, owner signed in on the VM console 2026-12-19): sign-in → token (0600) → library (8 games incl. Cyberpunk 2077: 76.5 GB with 2 owned DLCs, needs MSVC2012/2013/2015 x64 + MSVC2015); install of Jedi Outcast end to end in 1.4 min (download, `redist` ISI+DirectX, script interpreter and DXSETUP /silent through rok-run, exit 0, d3dx9 DLLs present, Start + desktop entries); Play from the entry → jk2sp.exe on GE-Proton11-19 in the sandbox, game mode on while it runs. Note: with `STORE=gog` umu-protonfixes logs "gamefixes-gog.umu-6030 has no attribute main" (its fix module for that id is not a GOG-style module); harmless, the game starts. Not yet: cloud saves (`gogdl save-sync`), updates of installed games, Cyberpunk on the real PC.

## 2026-12-19 — No login data in the image or ISO (owner)
- Owner: "none of my login data may reach the ISO or the build". Checked: build sources (Windows folder and the WSL copy with its git history) and the built image contain no store tokens, Steam login files or test-account passwords (only `rok-gog` code that reads the `access_token` field). The owner's GOG/Steam sign-ins exist only in the test account `alex` on the Hyper-V VM.
- Guard: `99-cleanup.sh` fails the build if a GOG/Epic/Heroic/legendary/Steam login file or a filled `"refresh_token"` is found under /etc, /usr/share/rok, /usr/libexec/rok, /var/home, /root, /opt.
- Rule: never copy files from a test VM's home into the repo; test credentials stay in the session scratchpad.

## 2026-12-19 — Epic = ROK OS's own window too (rok-epic, legendary)
- Owner: "the Epic app must work: I have Hogwarts Legacy and Mass Effect Legendary Edition there". Same model as GOG, Heroic never seen.
- **`rok-epic`** (same UI as rok-gog): Epic's own sign-in page (`epicgames.com/id/login` → `/id/api/redirect`, whose JSON `authorizationCode` is read from the page and passed to `legendary auth --code`); library `legendary list --json --third-party` (DLC/add-ons hidden; covers from keyImages); install `legendary -y install --base-path ~/Games/Epic --platform Windows --with-dlcs --skip-sdl` (progress parsed, resumable, free-space check from `info --json` manifest sizes); then the game's **prerequisites** (`manifest.prerequisites` path/args — legendary does not run them on Linux) through rok-run; Play = `legendary launch <app> --wine /usr/bin/rok-run` (online auth/DRM tokens by legendary; `ROK_FORCE_GAME`, `ROK_GAMEID` from the umu database with `store=egs`, `ROK_STORE=egs`).
- **EA titles sold on Epic** (customAttributes `ThirdPartyManagedApp` = Origin / the EA app, e.g. Mass Effect LE): legendary cannot download them. rok-epic installs the EA app into the games folder (`rok-install-apps ea`, silent) and runs `legendary launch --origin --wine rok-run`, which activates the game on the EA account and opens the EA app (`rok-run start origin2://…`, new: opens a store link inside the games prefix with `start.exe /wait`). The user signs in to EA and installs there; Play repeats the origin launch.
- Back end: Fedora package **legendary** 0.20.34 (GPL-3.0, `05-packages.sh`), config in `~/.config/rok/epic/legendary` (`LEGENDARY_CONFIG_PATH`; user.json 0600). Heroic is no longer offered in Welcome (Epic and GOG are ROK windows).
- Verified (VM, owner signed in on the console 2026-12-19): sign-in → library (45 titles incl. Hogwarts Legacy 88.6 GB; Star Wars Squadrons and The Sims 4 marked Origin = EA path); PlateUp! (334 MB) installed in 12 s with Start + desktop entries; Play → PlateUp.exe on GE-Proton in the sandbox, game mode on, back to balanced after. Not yet: the EA path on a real EA title, Hogwarts on the real PC.
- Play does not use `legendary launch` directly (it starts the game with Popen and exits, so the game would leave its launcher's scope): `legendary launch --json` gives the exact command (with Epic's one-time exchange code), rok-epic runs and waits for it.
- **Sign-in codes never in logs**: rok-run masks `AUTH_PASSWORD=`, `epicovt=`, `password=`, `token=`, `exchangecode=` arguments in `rok-run.log` (found when the first Epic launch logged the exchange code; that VM log line was masked too).
- Anti-cheat notice in rok-epic: `/usr/share/rok/compat/anticheat-blocked-epic.tsv` (VALORANT, Rainbow Six Siege, Fortnite) shown on the card and in the install question.
- **Store icons**: our own `org.rokos.GOG.svg` / `org.rokos.Epic.svg` (ROK tile + store name as text + glow line). The stores' logos are trademarks; a company-made OS showing them as its own app icon suggests an official/endorsed app. Owner asked (2026-12-19) whether we may use them: not without permission — the company can ask GOG/Epic under their brand guidelines; until then, names only (nominative use).

## 2026-12-19 — Ubisoft Connect checked end to end; game mode for launchers; 3 bugs fixed
- Owner asked whether Ubisoft can be like GOG/Epic. No: Ubisoft has no open download client (GOG has gogdl, Epic legendary), so games come only through the official **Ubisoft Connect**, which runs with Proton in the games folder. Its Start icon is its own (extracted from its exe) — fine, it is the user's own copy of Ubisoft's app.
- Bugs found on the VM and fixed (all from the 2026-12-18 move of the stores to the Proton games folder):
  1. Welcome's Ubisoft/EA/Battle.net install failed: the installer was downloaded to `~/.local/state/rok/installers`, which the games sandbox does not show ("Executable not found"). Now `~/Games/.rok-installers`.
  2. Their Start entries did not start: rok-run compared the real path of the shortcut (`/var/home/…`) with `$HOME/…` (`/home/…`, a link), so a launcher was not seen as a game and went to Fedora Wine in the programs folder ("Could not translate the specified Unix filename"). Comparisons now use real paths (games folder, session view, installed-program check); a .lnk inside a Windows folder opens by its `C:\` path under Proton.
  3. Duplicate Start entries: Ubisoft writes the same shortcut under `Programs/Ubisoft/UbisoftConnect` and `…/Ubisoft Connect` (now one entry per name), and GOG's install scripts write `<game> [GOG.com]` shortcuts for games that already have a rok-gog entry (skipped; also anything pointing into `~/Games/GOG` or `~/Games/Epic`).
- **Game mode for launchers** (`rok-launcher-games-watch`): when rok-run starts Ubisoft Connect / EA app / Battle.net / GOG Galaxy / Epic or Rockstar launcher, it no longer holds Performance for the launcher's lifetime. The helper scans every 5 s for this user's Windows programs whose WINEPREFIX is the games folder and which are not launchers/helpers/C:\windows programs; one running ≥ 10 s gets `rok-game-boost`. Verified on the VM: Ubisoft Connect open → balanced; a game process in its folder → performance; game ends → balanced; helper ends with the launcher. (Test note: perl `$0` overwrites the environment; use `exec -a` for fake processes.)
- Verified: Welcome → Ubisoft Connect installs silently with Proton (`upc.exe` running, Ubisoft sign-in window) and starts from its Start entry.

## 2026-12-19 — More optional apps in Welcome
- Owner asked for more optional apps in Welcome. Added to "Apps for every day", **all off by default**, Flathub ids and sizes checked with `flatpak remote-info` on 2026-12-19:
  - Chat and calls: WhatsApp (web shortcut), Telegram (org.telegram.desktop, 127 MB), Signal (org.signal.Signal, 158 MB), Zoom (us.zoom.Zoom, vendor download), Microsoft Teams (web shortcut), Viber (com.viber.Viber, vendor download).
  - Music: Spotify (com.spotify.Client, vendor download).
  - Photo and video: GIMP (103 MB), Kdenlive (110 MB), OBS Studio (225 MB), Audacity (48 MB), HandBrake (44 MB).
  - Passwords: Bitwarden (215 MB), KeePassXC (23 MB). Remote help: RustDesk (38 MB), AnyDesk (vendor download). Tools: qBittorrent (16 MB), Visual Studio Code (vendor download).
- rok-install-apps: any id in `FLATPAK` installs through the generic Flathub path (Start entry `<app id>.desktop`); web apps (`m365`, `whatsapp`, `teams`) share `web_shortcut`.
- Verified on the VM: WhatsApp shortcut (Start + desktop) and qBittorrent 5.3.1 installed from Welcome's installer; Welcome lists 25 apps in 11 sections and detects installed ones.

## 2026-12-19 — Welcome apps in 12 categories; IT, VPN and remote-desktop entries
- Owner: add Remote Desktop Connection, PuTTY, FortiClient VPN-only, OpenVPN client, UniFi Endpoint (One-Click VPN); check what else is missing; short description per app; clear categories.
- Checked: **UniFi Identity Endpoint / One-Click VPN has no Linux client** (only Windows, macOS, iOS, Android — ui.com/identity, help.ui.com). **FortiClient VPN-only has no current Fedora package** (repo.fortinet.com has the full FortiClient 7.4/8.0; the VPN-only Linux build stopped at 7.0.x per Fortinet's forum); installing it would mean layering an RPM on the host. Not done: ROK OS uses what is built in.
- Built in, no download: Remote Desktop Connection = **KRDC** (already in Bazzite, hidden from the clean menu) shown as "Remote Desktop Connection"; **VPNs** through NetworkManager: FortiGate SSL VPN (NetworkManager-openconnect, "Fortinet SSL VPN" in Settings), OpenVPN, WireGuard, L2TP/IPsec. Welcome's VPN switches add "VPN connections" (`kcm_networkmanagement`) and "Add a VPN" to Start.
- **`rok-vpn-import`** (new, libnm): double-click an `.ovpn` file (mime default) or use "Add a VPN" for `.ovpn` / WireGuard `.conf` (UniFi WireGuard server/Teleport files, routers). Reads them with NetworkManager's own OpenVPN editor plugin / `NM.conn_wireguard_import`, saves the VPN **for the current user** (`connection.permissions user:<you>` → polkit `settings.modify.own` = yes; system-wide connections need an administrator, `auth_admin_keep`), autoconnect off, keeps the file name as the VPN name. Verified on the VM as domain user alex: both test VPNs added without a password, off, user-owned; removed after the test.
- Added from Flathub (ids checked 2026-12-19): PuTTY (uk.org.greenend.chiark.sgtatham.putty), FileZilla, WinBox (com.mikrotik.WinBox), Wireshark, Angry IP Scanner (org.angryip.ipscan), Dropbox (vendor download). Not on Flathub: TeamViewer.
- Welcome "Apps for every day" now: 35 apps in 12 categories (Office · Email and PDF · Chat and calls · Music and video · Photo, video and sound editing · Remote desktop and remote help · VPN · Network and IT tools · Passwords · Files and downloads · Programming · AI assistant), one short line each (what it does + size or "downloaded from the maker"/"built in"). Defaults unchanged: LibreOffice, Okular, VLC on; everything else off.

## 2026-12-19 — Correction: UniFi Endpoint HAS a Linux app → in Welcome (rok-unifi-endpoint)
- The entry above was wrong: the first search found only old pages. Owner: "on CachyOS you installed it for me and it works". Ubiquiti ships **UniFi Endpoint Linux** (.deb/.rpm, x86_64) on ui.com/download/app/endpoint-desktop; latest 1.1.7-28 (2026-09-25), named with its file URL and SHA-256 by Ubiquiti's update API `fw-update.ui.com/api/v2/firmware-latest?…unifi-endpoint-desktop-app-rpm…`.
- Inspected read-only before use: proprietary licence, unsigned RPM (checksum from the API over HTTPS), 230 MB installed in /usr/lib/UniFi-Endpoint, Avalonia app + per-user daemon (`UniFi-Endpoint-Daemon.socket/.service` in /usr/lib/systemd/user), polkit policy + rule (VPN actions for the active local user), NetworkManager unmanaged conf, wg-quick (WireGuard). Requires ca-certificates, glib2, libicu, libnotify, libsecret, polkit, xdg-utils — all in the image. %post: `groupadd unifi-endpoint` (only for its certificate install actions; members added by an admin), cache/polkit/NM reloads.
- Cannot ship it (licence) and it needs the host (not an app box): **`/usr/libexec/rok/rok-unifi-endpoint install|remove|status`** (root, pkexec, polkit `org.rokos.unifi-endpoint` = auth_admin_keep): asks the API, accepts only `https://fw-download.ubnt.com/data/unifi-endpoint-desktop-app-rpm/*.rpm`, downloads, checks SHA-256 and package name, `rpm-ostree install --apply-live` (falls back to the next restart), then `systemctl --global enable UniFi-Endpoint-Daemon.socket` (the package does not enable it; without it the app cannot connect). uupd keeps layered packages through updates (it has an rpm-ostree driver). Remove: disable socket + `rpm-ostree uninstall` (next restart).
- Welcome → VPN: "UniFi Endpoint (One-Click VPN)" (asks for the administrator password) + "WireGuard" (file import; was "UniFi VPN").
- Verified on the VM: install in 5.4 min (mostly download), applied live (`result=ready`, LocalPackages unifi-endpoint-1.1.7-28), app UIDSTD.Avalonia starts, daemon socket+service active, Welcome shows it installed. Not tested: sign-in and a real One-Click VPN connection (owner's UniFi account).
- Not done: the layered RPM is not updated automatically (Ubiquiti has no repo); a later version of rok-unifi-endpoint can re-check the API weekly.

## 2026-12-19 — Welcome: internet first, PC name, nothing preselected (owner)
- Owner: Welcome must make sure the PC is online before downloading what the user picks; nothing is preinstalled or preselected by us; PC name, user and network should be set by the time Welcome runs.
- Checked: the installer (Anaconda web UI, `iso/src/build.sh` profile `rok`) creates the user (name + password) but hides its network page and **asks no PC name** (left generic); no Flatpak/app is preinstalled (`bazzite-flatpak-manager` only configures Flathub and theming; `preinstall.d` empty); Welcome had LibreOffice, Okular and VLC switched on by default.
- Welcome pages now: Start → **Connect to the internet** → **Name this PC** → Look → Browser → Apps → Weather → Gaming → Done.
  - Internet: live state from NetworkManager (libnm connectivity FULL + primary connection name, re-read every 3 s; a forced re-check is not allowed for normal users and not needed), "Choose a Wi-Fi network…" opens `kcmshell6 kcm_networkmanagement`; Next becomes "Skip" while offline; installs started offline are not attempted — the Done page says to connect and reopen Welcome.
  - PC name: suggestion `ROK-XXXXXX` (random) when the name is generic, else the current one; Windows rules (1–15 letters/digits/hyphens, not only digits, no leading/trailing hyphen); applied with `hostnamectl hostname` (hostnamed → polkit asks the administrator password); a domain-joined PC (`realm list`) keeps its domain name (field locked).
  - **No app, browser or store is switched on by default** (LibreOffice/Okular/VLC were). Browser page still needs one browser chosen to continue.
- Verified on the VM (domain user): page order, "Connected to the internet — Wired connection 1", domain lock of the PC name, name validation; nothing preselected.

## 2026-12-27 — Installer starts by itself; simple boot menu

- Owner: installing must be as simple as Windows 11 ("no normal install window"). Before, the stick opened a live desktop with a small "Install / Try" dialog, then Anaconda's window.
- Boot menu (`iso/src/iso.yaml`): **Install ROK OS** (default, kernel option `rok.install`), **Try ROK OS (nothing on this PC is changed)**, **Install ROK OS (safe graphics)** (`nomodeset rok.install`); timeout 10 → 5 s.
- `rok-live-welcome` (`iso/src/build.sh`): with `rok.install` it starts `liveinst` by itself after 3 s; if the installer is closed without installing, the welcome dialog offers it again. "Try" keeps the old dialog.
- Secure Boot note before the installer (only if `mokutil --sb-state` says enabled): installing with it on works (the installer already queues the Universal Blue key, `rok-post.ks`, one MOK screen at the first start); or restart and turn it off. HANDOFF said "the installer does not queue the key yet": that was out of date.
- `/etc/skel/.config/kwinrulesrc`: KWin rule for window class `liveinst` (Anaconda Web UI's Firefox, `MOZ_APP_REMOTINGNAME=liveinst` in `webui-desktop`) → maximized.
- The 2026-12-27 stick ISO was made on the owner's PC without the build PC: `unsquashfs` of the 19.12 ISO, the same files changed, `mksquashfs -comp zstd -Xcompression-level 9 -b 1M`, `xorriso -as mkisofs -iso-level 3` with the same UEFI layout (EFI FAT image as appended GPT partition 2; its own `grub.cfg` changed with `mcopy`). Scripts: the owner's archive. The next normal build (`tools/build-iso.sh`) makes the same result from this repo.
- VM test 2026-12-27 (QEMU/KVM, 4 GB RAM, Secure Boot off, stick ISO of 11:04): boot menu, installer start, all steps (language, date and time, disk, encryption, account, review) pass; the install then failed at "Software installation": `ostree container image deploy` → `write /var/tmp/container_images_…: no space left on device`. The live `/var/tmp` is a tmpfs of 50% RAM (2 GB here); the largest image layer is ~4.9 GB, so any PC with 8 GB RAM or less fails.
- Fix (`interactive-defaults.ks`, `%pre-install`): bind-mount `<target>/.rok-install-tmp` (on `/mnt/sysroot` or `/mnt/sysimage`) over `/var/tmp`; `rok-post.ks` ends with a `%post --nochroot` that unmounts it and deletes the folder. Works with any RAM size. Not yet on the stick: the rebuild on the owner's PC was stopped for low memory; to verify in the VM after the rebuild.
- VM test 2 (same VM, ISO with the /var/tmp fix): the image deploy passed (the /var/tmp fix works); then Anaconda's PrepareOSTreeMountTargets failed: `systemd-tmpfiles --create --boot --root=/mnt/sysroot --prefix=/var/home` exited 73. Cause: the live root comes from the bootc image, where `/mnt` is a symlink to `var/mnt`; tmpfiles resolves `--root` to `/var/mnt/sysroot`, treats `/mnt/sysroot/var/home` as outside the root and refuses to create it. The 2026-12-19 ISO had the same bug (it never got that far in a test). Fix in `iso/src/build.sh`: replace the `/mnt` symlink with a real directory in the live root.

## 2026-12-27 — GitHub org rok-os, signed updates, security rebuilds every 6 hours (owner)

- Owner: create the signing key, publish updates from GitHub, repo **public** (like Bazzite; builds are free), security fixes fast.
- GitHub: new org **rok-os** (`rok-it` is taken by an unrelated user since 2018). Images: `ghcr.io/rok-os/rok-os` and `ghcr.io/rok-os/rok-os-nvidia`; `REPO_ORGANIZATION`/`IMAGE_VENDOR` = `rok-os`.
- Signing: cosign key pair; private key only in the Actions secret `SIGNING_SECRET` (never on disk after upload), `cosign.pub` in the repo root. `build_files/22-signing.sh` installs it as `/etc/pki/containers/rok-os.pub`, adds a `sigstoreSigned` entry for `ghcr.io/rok-os` to Bazzite's `/etc/containers/policy.json` (other entries kept) and `registries.d/rok-os.yaml` (`use-sigstore-attachments`). The installer switches with `--enforce-container-sigpolicy`, so the origin is `ostree-image-signed:` and an unsigned or foreign image is refused. Before: `ostree-unverified-registry:` (no check).
- Security updates: `build.yml` runs every 6 h (was daily). A `check` job compares the digests of `bazzite:stable` and `bazzite-nvidia:stable` (+ commit) with the last good build (actions cache key); scheduled runs with nothing new skip the build, so PCs do not download identical images. Pushes and manual runs always build. PCs: `uupd.timer` (Bazzite) downloads system + Flatpak updates in the background; they apply at the next restart; ROK's night restart (`rok-update-restart.timer`) restarts at ~05:00 only when nobody uses the PC.
- Public repo: `tools/export-public.sh` copies HEAD without owner notes (`HANDOFF.md`, `ROK OS.md`, `CLAUDE.md`, `docs/PROGRESS.md`, `docs/games-owner-pc.md`), replaces internal IPs/paths, and refuses to export if any are left. The full private history stays local + NAS bundle; the public repo starts with a fresh history.

## 2026-12-28 — Installer ISO boots from Ventoy sticks (owner bug)

- Owner report (photo, laptop and desktop): the ISO on a Ventoy stick stops in dracut emergency mode: `cp: can't create '/lib/dracut/hooks/pre-udev/99-ventoy-inotifyd-start.sh'`, `/dev/ventoy does not exist`. Same failure is reported for Fedora 45 live ISOs on Ventoy.
- Cause: dracut 107+ (Fedora 45 ships dracut-111) keeps hooks in `/var/lib/dracut/hooks`; Ventoy still copies its hooks to `/lib/dracut/hooks`, so they never run and the ISO is not found.
- Fix (`iso/src/initrd-ventoy-link.py`, called from `iso/src/build.sh`): the live initramfs gets `/usr/lib/dracut/hooks -> ../../../var/lib/dracut/hooks` **inside its zstd stream**. Only the live ISO changes; installed systems are untouched.
- First try (same day) appended a separate cpio after the zstd stream. It booted in the VM with Ventoy 1.1.19, but on the owner's stick Ventoy unpacks the initramfs itself, failed on the extra part (`zstd: /initrd001: not in zstd format`) and never saw the link.
- The VM test missed it because it booted the ISO as a CD. The test now also boots the ISO from a Ventoy disk (`docs/TESTING.md`).

## 2026-12-28 — Simpler installer, time zone from the city, Remote Desktop in Start (owner test on a laptop)

- Owner: the date-and-time page was "buggy" (automatic time zone did not find him; searching "Romania" finds nothing because the list is by city), "Deployment starting: localhost/rok-os:testing" means nothing to a user, Remote Desktop Connection was missing from the program list, and the installer never asks for Wi-Fi.
- Installer (`iso/src/build.sh`): `anaconda-screen-date-time` hidden (`hidden_webui_pages`), kickstart `timezone Etc/UTC --utc`. Geolocation stays off in the installer (it would send the IP address before the user agreed). "Storage configuration" stays visible because it holds "Encrypt my data" (security first).
- Installer texts: the payload progress lines in pyanaconda's `rpm_ostree/installation.py` are replaced by "Copying ROK OS to your disk. This takes 10 to 40 minutes, please wait…" / "ROK OS is copied. Finishing…"; the Fedora feedback QR code on the last page is hidden with CSS (`.feedback-section`). The build fails if Anaconda changes those strings.
- Welcome: the city chosen on "Where are you?" also sets the time zone (`timedatectl set-timezone`, zone from the BBC locator result). New polkit rule `50-rok-timezone.rules`: the active local user may change only the time zone without a password, like on Windows; setting the clock still asks.
- KRDC is no longer hidden: it shows in Start as "Remote Desktop Connection" (`25-desktop.sh`). Bazzite ships it; it costs nothing until opened.
- Not changed: the user name is filled in from the full name (my VM test typed into both fields, which gave "tusertester"; a user who only types the full name gets a normal name).
- Still open: Wi-Fi list inside Welcome's internet page (now a button opens KDE's network settings); date/time format choice in Welcome; "Detect my location" on the owner's laptop (probably no internet at that moment, to confirm).

## 2026-12-28 — Welcome: Wi-Fi list, date format, location without GeoClue (owner)

- Owner: the installer never offers Wi-Fi, he wants DD/MM/YYYY and HH:mm, and "Detect my location" did not find him on the laptop.
- Wi-Fi: the "Connect to the internet" page lists nearby networks itself (libnm, the strongest access point per name, up to 12, a scan every 15 s while the page is open), like Windows 11 setup. Click a network → type the password → Connect. A wrong password asks again and the failed profile is not kept. Open/OWE networks connect at once; company (802.1X) and WEP networks open KDE's network settings ("Network settings…" button, also for hidden networks). The installer itself still has no Wi-Fi page: Anaconda's Web UI has none, and the live desktop's Wi-Fi icon already works before the installer starts.
- Date and time: "Where are you?" has a "Date and time" row with four choices shown as today's date (28/12/2026 14:30 default, 28.12.2026, US 12/28/2026 2:30 PM when the city is in the US, ISO 2026-12-28). Applied with `rok-formats --apply` (new command-line mode of Start › Date and time formats): taskbar clock at once, KDE region `LC_TIME` (en_GB for DD/MM/YYYY) after the next sign-in.
- Location: GeoClue's Wi-Fi source needs an agent, which KDE does not have; the demo agent we started was not enough on the laptop. Welcome now asks BeaconDB (`api.beacondb.net/v1/geolocate`, the same service Fedora's `/etc/geoclue/conf.d/99-beacondb.conf` uses) directly: the BSSIDs and signal of nearby access points (no names, `_nomap` networks left out), once, only when the button is pressed. GeoClue stays as the fallback. With no Wi-Fi the answer is IP-based (~25 km) and, as before, only shown as a list to choose from. Offline, the message says so instead of "could not be found".

## 2026-12-28 — Remote Desktop settings, like Windows (owner)

- Owner: other people must be able to connect to a ROK OS PC and the other way round, "the way Windows has RDP", with no extra remote-support program.
- Start › **Remote Desktop settings** (`rok-remote-desktop`, like Settings › System › Remote Desktop): one switch, off by default; shows the PC address and user name to give to the other person, who is connected now, and opens KRDC ("Remote Desktop Connection") for the other direction.
- Server: KDE's KRdp, as for the company policy. Only the signed-in user can connect, with this PC's password (KRdp checks the name against the session's user, then PAM). They see the open session, not a second one.
- Firewall: `rok-remote-desktop-helper` (pkexec, `org.rokos.remote-desktop`; on = administrator password, off and status = no password) adds rich rules for 3389/tcp in zone `rok` for private addresses only (10/8, 172.16/12, 192.168/16, 169.254/16, fc00::/7, fe80::/10) and removes them when turned off. New connections: at most 20 a minute per rule, because PAM on Bazzite has no lockout (`pam_faillock` is off). Accounts without a password are refused (`pam_unix nullok`). The policy uses a plain port, so the two do not undo each other; when a policy ends, a server the user turned on keeps running.
- Screen permission: `kde-authorized / remote-desktop / org.kde.krdpserver` is set in the portal's permission store, as KDE's own settings page does, so nobody has to press "Share" on the PC. Now also for the company policy.
- "Someone is connected to this PC" message with **Disconnect and turn off** (`rok-remote-desktop-watch`, runs only while the server runs; every 3 s `ss` on port 3389).
- Windows Environment moved from 127.0.0.1:3389 to 127.0.0.1:**33389**: KRdp listens on all addresses and could not start while Windows ran. Containers made before keep 3389 (`podman port` is asked).

## 2026-12-28 — Welcome: network cable shown next to Wi-Fi (owner)

- Owner: a desktop may have no Wi-Fi card, only a cable. The cable already connected by itself and the Wi-Fi list was hidden without an adapter, but the page did not say so.
- "Connect to the internet" now has a "Network cable" row (libnm `DeviceEthernet`, virtual devices left out): connected / plugged in, connecting / plugged in but the router does not answer / not plugged in. The help text follows the hardware: cable only, cable and Wi-Fi, or no adapter at all (USB adapter or phone tethering). Without a Wi-Fi card the page shows a cable icon.
