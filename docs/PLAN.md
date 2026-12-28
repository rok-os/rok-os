# ROK OS — execution plan

Target: **MVP in ~8 weeks, public 1.0 in ~14 weeks** (one person full-time equivalent; Alex's test time is usually the bottleneck).
Each phase lists: what Claude Code does, what Alex does, and how we know it is done.
Legend: `[ ]` todo · `[~]` written, not yet run in CI/VM · `[x]` done and verified · **(Alex)** needs Alex · **(verify)** check upstream first, record result in `docs/DECISIONS.md`.

---

## Phase 0 — Bootstrap (week 1)

**Alex**
- [ ] **(Alex, later — owner 2026-12-12: nothing on GitHub for now)** Create a GitHub account (or organization `rok-it`), enable 2FA with an authenticator app.
- [ ] **(Alex)** Install Claude Code on his PC and log in to GitHub from it (`gh auth login`) — Claude gives exact steps.
- [ ] **(Alex)** Pick the final OS name (can stay "ROK OS" for now).

**Claude Code**
- [~] Create the repo from `ublue-os/image-template` (private for now; public at MVP announcement — ask Alex first). Local repo ready in `Downloads\OS`; pushed to GitHub once Alex's account exists.
- [x] Add `CLAUDE.md`, `docs/PLAN.md`, `docs/DECISIONS.md`, `docs/TESTING.md`, `LICENSE` (GPL-3.0), `SECURITY.md`, `README.md` (+ `docs/DESIGN.md`, `docs/PROGRESS.md`).
- [ ] Repo security: branch protection on `main` (PR + green CI required), secret scanning, Dependabot for Actions, signed commits if practical.
- [ ] Generate the cosign key pair on Alex's machine, store the private key with `gh secret set SIGNING_SECRET`, commit only `cosign.pub`. The private key is never printed.

**Done when:** repo exists, protected, with docs in place and the signing secret set.

**Until GitHub exists:** build locally on a Fedora VM on Proxmox with podman + `just build` (HANDOFF.md §3).

---

## Phase 1 — Base image + CI (week 1–2)

- [~] `Containerfile` FROM `ghcr.io/ublue-os/bazzite:stable`; matrix build for `bazzite-nvidia:stable` → `rok-os` and `rok-os-nvidia`.
- [~] `build_files/branding.env` + `os-release` override (NAME, PRETTY_NAME, HOME_URL, SUPPORT_URL, BUG_REPORT_URL) + `image-info.json` pointing updates at our image.
- [~] Workflow `build.yml`: build on push to `main`, on PRs (no push), daily schedule (to pick up Bazzite updates); push to `ghcr.io`; sign with cosign; end with `bootc container lint`. Plus `lint.yml` (shellcheck, forbidden files, config parsing) and `build-disk.yml` (ISO per variant).
- [~] Tags: `:latest` (stable), `:testing` (every `main` build), date tags for rollback. (`:latest` promotion workflow comes with phase 10.)
- [~] `docs/TESTING.md`: how Alex rebases a test VM onto our image (exact commands, signed-image steps from the image-template README) + look checklist.
- [x] Test VM boots `rok-os:testing` (2026-12-12, done by Claude on Proxmox VM 111 via `bootc install to-disk`, updates via `bootc switch` from a local registry; screenshots in `docs/screenshots/`). Still to do with the ISO: UEFI boot, signed-image rebase.

**Done when:** both images build and sign in CI; the test VM boots `rok-os` and `rpm-ostree status`/`bootc status` shows our signed image.

---

## Phase 2 — Make it clean (week 2–3)

- [ ] Inventory the base: list enabled system/user services, autostart entries, preinstalled RPMs and Flatpaks on Bazzite; save to `docs/baseline.md` with RAM at idle (`free -m`, `systemd-cgtop` snapshot) measured in the VM.
- [ ] **(verify)** Remove Steam, Lutris and other optional apps from the image (`dnf5 remove`) without breaking dependencies. If removal breaks the image, evaluate `ghcr.io/ublue-os/aurora` as base instead and record the decision.
- [ ] Disable non-essential services by default (candidates: file indexing/Baloo, ABRT, background PackageKit/Discover update checks, ModemManager, CUPS → socket-activated, Bluetooth → on demand). Each one logged in `DECISIONS.md` with reason.
- [ ] Remove Bazzite-specific first-boot portal and branding (logos, wallpapers, Plymouth, KDE look-and-feel defaults, MOTD); replace with neutral ROK branding. Keep a short "based on Bazzite / Fedora" credit in About.
- [ ] Limits: journald max size (~100 MB), `/tmp` as tmpfs, systemd-tmpfiles cleanup of user caches older than N days, keep only 2–3 deployments.
- [ ] Defaults: show file extensions in Dolphin, bottom taskbar + Start-style launcher, Windows-like shortcuts (Win, Alt+Tab, Win+E), English UI.
- [~] English only: strip UI translations (`/usr/share/locale/*/LC_MESSAGES` except `en*`, Qt `.qm` files), `%_install_langs en_US:en`; keep keyboard layouts and regional formats. Measure disk saved.
- [ ] **(verify)** Which of these Bazzite already does before we touch them: `/tmp` on tmpfs (Fedora default), zram, BBR/fq, NTSYNC, journald size.
- [ ] **(verify)** If Steam is removed, does any `ujust` recipe or Bazzite service still expect it? If we fall back to Aurora, note that we lose Bazzite's gaming kernel (Aurora uses the Fedora kernel).

### Visual identity (owner goal: superb graphics) — see `docs/DESIGN.md`
- [x] Brand palette (WCAG AA checked), logo, wallpapers (light + dark), KDE colour schemes, generators in `artwork/`.
- [~] Plasma global theme `org.rokos.desktop` (colours, fonts, wallpaper, splash), Plasma Login + lock screen with our background, Konsole profile, GTK settings, taskbar pins / Start favourites, About page.
- [~] Plymouth boot splash with our logo (spinner theme watermark, initramfs rebuilt).
- [ ] **(Alex)** Screenshots from the VM of boot, login, desktop light/dark, lock screen → fix anything that looks off.

**Done when:** idle RAM in the VM is measured and lower than baseline; no Bazzite branding visible; nothing optional installed.

---

## Phase 3 — Security (week 3–5)

- [x] Confirm SELinux enforcing; add a `rok-selftest` check. (Enforcing on both test VMs, 2026-12-14.)
- [x] firewalld: default zone with no inbound services; SSH server disabled by default. (2026-12-13: zone `rok`, Android zone `rok-android`; see DECISIONS)
- [x] Secure Boot: **Device Security** app (`rok-security`) shows Secure Boot state and prepares the ROK OS (Universal Blue) key with `mokutil` like `ujust enroll-secure-boot-key`, then shows the exact MOK-screen steps; `rok-selftest` reports Secure Boot + key state (2026-12-14).
- [x] Disk encryption: part of the **Device Security** app (`rok-security` + root helper `rok-security-helper` via pkexec; first named Disk Encryption): TPM 2.0 auto-unlock (PCR 7+14, like Bazzite's `luks-enable-tpm2-autounlock`), optional PIN, recovery key (save to file). Opt-in, explained. Verified on a LUKS2 test device in the VM (2026-12-14). **Still open:** the installer's "Encrypt my data" (phase 7) and a boot test on a real encrypted install.
- [x] Snapshots of user data: installer layout = subvolumes `root`/`var`/`home`; snapper config `home` at first boot (`rok-snapshots-setup`), hourly/daily/weekly retention + free-space cleanup; game libraries and caches excluded (`rok-home-subvols`). Verified on the Hyper-V "ROK OS Btrfs" VM from the image (2026-12-14).
- [x] "Previous versions" in Dolphin: right-click > "Restore previous versions" (kio service menu) opens `rok-versions` (GTK 4/libadwaita, ROK palette): versions of a file (only distinct ones) or a folder, Open / Copy to… / Restore (current version to Trash first). Verified with screenshots on "ROK OS Btrfs" (2026-12-14).
- [ ] Secure Boot first-boot step: steps are in Device Security and `docs/TESTING.md` §3g. **Still open (phase 7):** the ISO install queues the key itself (Bazzite's installer does) and the installer guide shows the MOK screens; test the real MOK screen on a PC.
- [x] ClamAV, modes Off / On demand / Always on in **Device Security** (2026-12-14):
  - **On demand:** `rok-clamd.socket` starts clamd at the first check, `rok-clamd-idle.timer` stops it after 15 idle min; user path unit on `~/Downloads`; `rok-run` checks every new program before its first run (SHA-256 cache); `clamav-freshclam-once.timer`. 0 RAM between checks.
  - **Always on:** clamd + `clamonacc --fdpass` on the `/var/home` mount (fanotify), root quarantine, user notifications; confirmation states "about 1 GB of memory".
  - [ ] Still open: the choice in the Welcome screen (owner decides the default), USB-stick check (udisks hook), restore from quarantine, "Scan for viruses" in the Files right-click menu.
- [x] **(verify)** `umu-run` (pressure-vessel) inside an extra bubblewrap layer: works (nested user namespaces; GE-Proton + steamrt4, 7-Zip GUI, .bat) — verified 2026-12-14 on VM 111.
- [x] Wine isolation: `rok-run` runs Windows programs in bubblewrap (allow-list: prefix, Proton/umu, Documents/Downloads/Desktop/Pictures/Music/Videos/Games, extra folders in `~/.config/rok/windows-folders`), private PID namespace, filtered session D-Bus, no ssh-agent/keyring sockets, restore points and `/sysroot` hidden. Settings UI for extra folders → `rok-center` (phase 6).
- [x] Flatpak permissions visible and editable from Settings: KDE's own page (`flatpak-kcm`, "Application Permissions", already in Bazzite), linked from Device Security → App permissions (2026-12-14).
- [x] Automatic security updates: Bazzite's `uupd.timer` (daily 04:00, persistent) stages image + Flatpak updates, applied at the next restart, never forced. ROK adds: pause 7 days (`/etc/rok/updates-paused-until`, ExecCondition `rok-updates-allowed`, ends by itself), Update now (`uupd-manual`), "Update ready: restart to finish" in Device Security; `rok-selftest` "Updates" (2026-12-14).
- [x] `SECURITY.md` with how to report vulnerabilities. (Points to GitHub private reporting; needs a contact that works before the repo exists — decide with Alex at phase 10.)

**Done when:** `rok-selftest` shows SELinux enforcing, firewall on, Secure Boot state, snapshot timer active, ClamAV mode; an EICAR test file in Downloads is detected; a Wine app cannot read `~/.ssh`.

---

## Phase 4 — Windows compatibility, level 1 (week 2–4, parallel with Phase 3)

- [ ] **(verify)** Whether Bazzite already ships `umu-launcher`; otherwise install it. Default Proton build (GE-Proton or proton-cachyos) downloaded on first use, not baked into the image.
- [ ] `rok-run` handler: for `.exe`, `.msi`, `.bat`, `.lnk` → look up `compat-db` by file name/hash → run with `umu-run` (`msiexec /i` for MSI) in the right prefix, or offer the Windows Environment, or explain why it cannot work + alternatives.
  - 2026-12-16: the runtime is Fedora's Wine (`ROK_WINE_RUNTIME=wine`, the default when `/usr/bin/wine` exists); Proton stays as the fallback. **Code written, not deployed:** waits for the Fedora Wine re-test and the `wine` packages in `05-packages.sh`.
  - Owner wish: double-clicking Adobe Reader, Office or Teams setup → "This program runs in the Windows Environment. [Install]" → installed there, desktop icon opens it as a window.
  - Known issue: each `rok-run` gets its own sandbox (own PID namespace and `/tmp`), so two Windows programs open at once run two Wine servers on the same Windows folder. The last one to close can overwrite the other's registry changes. Fix: one long-lived "Windows session" sandbox per user, which later launches join through a small control socket.
- [ ] MIME + `.desktop` associations so double-click works; binfmt_misc entry so `./app.exe` works from a terminal.
- [ ] One shared default prefix, prepared on first `.exe`: VC++ 2005–2022, .NET (Mono / official .NET via winetricks-equivalent), DirectX components, core fonts — **downloaded on the user's machine**, never shipped by us.
- [ ] Start-menu shortcuts created automatically after an installer finishes; uninstall from the app list removes the shortcut and the app's files.
- [ ] Clear error UI: "This program is not compatible. Options: [Windows Environment] [Free alternative: X] [Learn why]".
- [x] **Steam: Windows games without settings** (owner 2026-12-18, Mass Effect): `rok-steam-setup` before every Steam start turns on Steam Play for all titles (Proton Experimental) and applies per-game fixes from `/usr/share/rok/compat/steam-games.tsv`; user choices are never overwritten. Verified in the VM (first Steam start keeps it); a real game install waits for Alex's PC. Game mode for Steam games done (`rok-steam-games-watch`). Anti-cheat notice done (`anticheat-blocked.tsv`).
- [ ] `compat-db` schema (YAML): app id, match rules, level (1/2/none), required runtimes, Wine/Proton overrides, notes, alternatives, tested date. Seed with top 30 home apps + top 30 games.

**Done when:** a test list of 30 common installers (7-Zip, Notepad++, VLC win, WinRAR, Office viewers, Steam-less games, etc.) installs and launches by double-click, with menu shortcuts, results recorded in `docs/COMPAT.md`.

---

## Phase 5 — Performance & fine-tuning (week 4–5)

Start from what Bazzite already does; change only with a measured reason.
- [ ] Measure baseline on Alex's real PCs: idle RAM, boot time (`systemd-analyze`), FPS in 3 fixed benchmarks/games, input latency where possible.
- [ ] RAM: zram (zstd) size and `vm.swappiness` tuned for zram; systemd-oomd killing the offending app instead of freezing.
- [ ] CPU: **(verify)** sched_ext schedulers available in Bazzite's kernel; pick a default (e.g. latency-oriented) and expose Economy / Balanced / Performance profiles in one place. Fedora (and so Bazzite) uses `tuned` + `tuned-ppd`, not power-profiles-daemon: build the profiles on tuned.
- [ ] Games: NTSYNC module loaded at boot (`/usr/lib/modules-load.d/ntsync.conf`) and used by Proton; GameMode + Gamescope auto-enabled for games; shader cache sizes.
- [ ] Disk: `noatime`, compression on btrfs, weekly `fstrim.timer`.
- [ ] Network: `net.core.default_qdisc=fq`, `net.ipv4.tcp_congestion_control=bbr`.
- [ ] Video: VA-API / NVDEC hardware decoding enabled by default (Firefox + player); HDR on in KDE where supported; PipeWire low-latency defaults; audio passthrough option.

**Done when:** every change has a before/after number in `DECISIONS.md`, and no benchmark got worse.

---

## Phase 6 — User experience (week 5–7)

- [ ] `rok-center` (Qt/QML): welcome screen on first boot — "What do you use this PC for?" [Games] [Office] [Family] [Movies & music] + antivirus mode + "Skip". Each pack installs only its Flatpaks/components.
  - Games: Steam, Heroic, Discord via **Vesktop** (the official Discord app cannot share screen with audio on Wayland).
  - Office: LibreOffice / ONLYOFFICE / Microsoft 365 web from Welcome (Rokit Suite is NOT in the image, owner 2026-12-15), plus KDE Connect, backup (Pika/Déjà Dup-like), OneDrive/Google Drive as folders.
  - Family: separate accounts helper, parental controls (app limits, DNS family filter).
  - Movies & music: VLC, Kodi.
  - Extras (Settings only): OpenRGB, Sunshine, Windows Environment.
- [x] ~~Rokit Suite built in~~ **Cancelled by the owner 2026-12-15** ("it should not be in the image"): removed again; Rokit stays a separate product. Old note: (owner wish 2026-12-12; 2026-12-15: .rpm build, 42-rokit.sh, Mail/Docs/Sheets menu entries and default apps done — see DECISIONS; still open: taskbar pin, theme check, signed package, Welcome note): Rokit Mail, Docs, Sheets preinstalled as default mail/calendar/office apps. Needs a Linux `.rpm` build of Rokit first (Rokit repo HANDOFF §4.4). Then `build_files/40-rokit.sh`: install the RPM, `mimeapps.list` defaults (.docx/.doc/.odt/.rtf → Docs, .xlsx/.xls/.ods/.csv → Sheets, mailto/.eml/.msg/.ics/.vcf → Mail), taskbar pin + Start favourite, Rokit self-updater off (updates come with the image), themes checked against `docs/DESIGN.md`. Removable from "Installed by ROK".
- [ ] Settings page "Installed by ROK": everything installed via packs, with one-click full removal.
- [ ] Buttons: **Update everything** (image + Flatpaks + firmware, user decides when), **Roll back to previous version**, **Clean up** (shows exactly what is removed and how much space).
- [ ] `rok-monitor` (Rust, target < 10 MB RAM): watches PSI/cgroups; notification "X uses 4.2 GB RAM (35%). [Close] [Ignore] [Don't ask again for X]"; Game Mode offer to pause heavy background apps.
- [ ] Remote Desktop: KRdp + KRDC present, **off by default**, switch + own password in Settings, visible "Someone is connected [Disconnect]" banner; WireGuard VPN setup page for access over the internet. (2026-12-15: company side done — GPO "Allow Remote Desktop" turns KRdp on with the user's own domain password; 2026-12-28: home-user switch and "someone is connected" message done — Start › Remote Desktop settings; WireGuard page still open.)
- [ ] "On Windows you used X → here you have Y" guide in the welcome screen; accessibility shortcuts.
- [x] **Linux installers as easy as Windows ones** (2026-12-17: `rok-install`; AppImage, .rpm, .deb, .flatpakref install/open/remove and the Flathub offer tested in the VM as a domain user; .dmg explained. Still to do: screenshots of each step with the VM console open, and the admin/--system flatpak path) (owner 2026-12-16: "double-click, Next, Finish, icon on the desktop"). One handler for every downloaded Linux package, shown as a short Install window (name, publisher, size, what it can access, [Install]):
  - `.flatpakref` / `.flatpakrepo` → Software (Discover) installs it.
  - `.AppImage` → copied to `~/Applications`, menu entry + desktop icon, update/remove from the same window (like Gear Lever).
  - `.rpm` → installed into a ROK-managed Fedora Distrobox container, app exported to the menu and desktop. No layering on the host, so the system stays atomic and updates never break. For drivers/VPN clients that must be on the host: explain, offer layering with one restart.
  - `.deb` → same, in an Ubuntu Distrobox container.
  - `.sh`/`.run` installers → run in a terminal window with a warning (they can change anything in the user's home).
  - Before installing, the vendor's native app on Flathub is offered when it exists (e.g. Spotify, Signal, Opera): updates come automatically there.
- [ ] Windows habits (owner 2026-12-16):
  - [x] **Ctrl+Alt+Del screen** (`rok-security-screen`, instead of Plasma's Leave dialog): Lock, Switch user, Sign out, **Change a password**, Task Manager, power button. Owner tested it in the VM on 2026-12-16: works.
  - "Change a password" works for local and **AD accounts**: PAM `passwd` through sssd, which changes the domain password and follows the domain password policy. Tested 2026-12-17 on the AD test domain (user alex): PASS.
  - Taskbar right-click menu → **Task Manager** entry. Task Manager (System Monitor, Ctrl+Shift+Esc) is checked in the VM: process list, End task, CPU/RAM/disk/network.
  - [~] **Custom date and time formats** (2026-12-18: exact pattern on the taskbar clock; File Explorer and other apps get the region with the same order, see DECISIONS) like Windows *Region → Additional settings → Time / Date*: short/long date and short/long time patterns typed by the user (e.g. `dd.MM.yyyy`, `HH:mm`), applied to the taskbar clock, Dolphin and Qt/KDE apps. Plasma 6 only offers locale presets, so ROK writes a per-user custom LC_TIME locale.
- [~] Office-compatible fonts in the image: Carlito and Caladea from Fedora's `google-carlito-fonts` / `google-crosextra-caladea-fonts` (the original 2013 Caladea; the google/fonts build of Caladea is ~4.5% narrower than Cambria and breaks Word layouts — measured in Rokit Docs).
- [ ] `rok-center` and every ROK app follow `docs/DESIGN.md` (Qt/QML with Kirigami, ROK palette, light/dark).

**Done when:** a non-technical tester (Alex or a family member) completes first boot, installs a pack, updates, rolls back and removes the pack without help.

---

## Phase 7 — ISO + MVP testing (week 7–8) → **MVP**

- [~] Installable ISO — 2026-12-16 built locally with Titanoboa's method (`tools/build-iso.sh`, DECISIONS); still: VM install test, NVIDIA variant, `build-disk.yml` in CI for both variants; checksums; published as a GitHub release asset (ask Alex before first release).
- [ ] Installer defaults: English (language page skipped by kickstart `lang`), encryption offer, partitioning guidance for dual boot; installer artwork per `docs/DESIGN.md`.
- [~] `rok-selftest` (first version in the image; grows with every feature): one command → readable report (image version, Secure Boot, SELinux, firewall, GPU/driver, VA-API, NTSYNC, zram, services, ClamAV mode, snapshot status, failed units).
- [ ] **(Alex)** Install from ISO on 2–3 real PCs; run the `docs/TESTING.md` checklist; send selftest outputs.
- [ ] Fix all blockers; record known issues in release notes.

**MVP done when:** ISO installs on all test PCs, checklist passes, no blocker open.

---

## Phase 8 — Windows Environment, level 2 (week 9–12)

- [x] **(verify)** WinBoat vs WinApps → neither; our glue on dockur/windows (MIT) + FreeRDP RemoteApp (DECISIONS 2026-12-16).
- [~] Opt-in flow (window `rok-windows-env` done 2026-12-16; still: offer it from rok-run's "not compatible" screen): "This program needs the Windows Environment (~3 GB RAM while running, your own Windows license — Pro/Enterprise/LTSC, Home is not supported). Set up?"
- [ ] Automated install: ISO downloaded from Microsoft on the user's machine, unattended setup (virtio drivers, RDP on, debloated), user enters own key.
- [ ] Seamless apps via RDP RemoteApp (FreeRDP); Windows apps appear in the Linux menu; shared home folder, clipboard, printers.
- [~] USB rules by vendor/product ID (uaccess rule + per-device switch done; automatic pass-through with notification still open): e-signature tokens (certSIGN, DigiSign, Trans Sped), fiscal printers, license dongles → passed to the VM automatically with a notification.
- [~] Lifecycle (start on demand + stop after 15 min with notification done; hibernate and snapshots open): start on demand, hibernate when idle, stop after N minutes with "freed 3 GB RAM" notification; snapshot before every install.
- [ ] Windows Defender stays on inside the VM.

**Done when:** an accounting app, an ANAF XFA PDF in Adobe Reader and one e-signature token work end to end on a test PC.

---

## Phase 9 — Business compatibility & compat DB (week 11–13)

- [ ] **(Alex)** List the business apps ROK IT clients use (e.g. Scala and others) and lend test licenses where possible.
- [ ] Test each on level 1, then level 2; write recipes into `compat-db`.
- [ ] Public compatibility page generated from `compat-db` (static page in the repo/site).
- [x] **Active Directory** (owner 2026-12-14) — done 2026-12-15: "Work or school" join, AD sign-in (Plasma + SSH), Domain Admins, Group Policy via samba-gpupdate + ROK OS ADMX, RADIUS/802.1X; tested on Samba AD (see DECISIONS). Still open: test against Windows Server AD + GPMC, user-scope GPOs. Remote Desktop policy and selftest line done 2026-12-15.: join the PC to a Windows domain and manage it from AD. **(verify)** what Bazzite ships (`realmd`, `sssd-ad`, `adcli`, `samba-common-tools`, `krb5-workstation`, `oddjob-mkhomedir`); add the missing ones. `rok-center` page "Join a domain" (domain, admin user, password → `realm join`), domain users log in at Plasma Login, home created on first login, login allowed by AD group (`realm permit -g`), sudo for an AD admin group, Kerberos single sign-on (Firefox, SMB shares). Limits to document: Windows GPOs do not apply to Linux (sssd only enforces GPO logon rights); machine settings come from the image instead. Test against a Samba AD DC or Windows Server VM on Proxmox; `rok-selftest` shows domain + sssd state.
- [x] **Push .msi from AD** (owner 2026-12-14) — done 2026-12-15 as the ROK OS ADMX policy "Install Windows programs" (computer account copies, per-user silent install at sign-in). Uninstall-when-removed not yet. Windows GPO "Software Installation" is ignored by Linux clients, so: a ROK client-side extension for `samba-gpupdate` (Samba's Linux GPO engine, extensible) + an ADMX/ADML template "ROK OS – Programs" (list of UNC paths to .msi, plus Flatpak app IDs). On policy refresh/boot the domain PC copies each .msi from SYSVOL/share with the machine Kerberos ticket and installs it silently via `rok-run` (`msiexec /i /qn`, shared prefix), creates Start entries, uninstalls when removed from the policy; state + errors in `rok-selftest`. Only Level-1-compatible MSIs work; others get a clear notice (later: route to Windows Environment, phase 8). **(verify)** Samba version in Bazzite ships `samba-gpupdate` and the `gp_ext` API; test with a Windows Server / Samba AD DC on Proxmox.
- [ ] Anti-cheat list: games that need Windows, with "Restart into Windows" option documented (dual boot assist comes in 1.1).

**Done when:** every listed client app has a tested status and recipe.

---

## Phase 10 — 1.0 release (week 13–14) → **v1.0**

- [ ] **(Alex)** Final name and domain (no OSIM filing, owner 2026-12-16). Website draft: `site/index.html` (Claude, 2026-12-16).
- [ ] **(Alex approves)** Make the repo public; announce.
- [ ] Release notes, install guide, known limitations (anti-cheat games, streaming DRM resolution, Windows Home not supported in Windows Environment).
- [ ] Update channel policy: `:latest` promoted from `:testing` only after the selftest checklist passes on test PCs.

---

## After 1.0 (backlog)

- 1.1: migration assistant (Documents/Pictures/Desktop from Windows partition or USB), assisted dual boot with "Restart into Windows" button for anti-cheat games.
- 1.2: CEI (Romanian e-ID) readers, fingerprint readers, more printers/scanners.
- 2.0: business policies (mandatory encryption, USB blocking, central management), managed updates for client fleets.

## ROK Glass look (owner 2026-12-15: "as close to Windows as possible, without copyright, more futuristic")

- [x] Generator `artwork/theme.py` (from palette.json):
  - Plasma style `rok`: glass panel, menus and tooltips, rounded, with blur; follows light/dark.
  - Taskbar indicators: violet→cyan line under the active app.
  - Aurorae window borders ROK-Dark / ROK-Light: 46 px caption buttons, red close, glow line on the active window.
- [x] Taskbar like Windows 11 (our own layout template): floating bar, weather on the left, Start and apps in the centre, tray and clock on the right.
- [x] The Welcome "look" page switches the window borders together with the colour scheme. rok-selftest has a "Look" line. Bazzite's terminal banner is removed.
- [x] Application style: a Kvantum theme, ROKGlassDark / ROKGlass (`artwork/kvantum.py`).
  - Rounded controls, a violet→cyan line under the focused field and under the active tab.
  - Gradient check boxes, radio buttons and progress bars.
  - Thin scroll bars; menus see-through with blur.
- [x] "Appearance" app (`rok-appearance`) to choose Dark or Light at any time (owner 2026-12-15). `rok-look-apply` switches the colours, icons, window borders, Kvantum and GTK apps in one go.
- [x] Start menu like Windows 11: our own plasmoid ROK Start (`org.rokos.start`), built on Plasma's kicker models.
  - Search at the top; Pinned grid with "All apps" (A–Z); Recommended recent files; the user and power actions at the bottom.
  - The Meta key opens it.
- [x] Lock screen in ROK Glass: the ROK clock (light time, "Tuesday, December 15", glow line). The password prompt sits over a blurred wallpaper.
- [x] Login and lock password fields and the Start search use the ROK Glass text field (rounded, glow line when focused; Plasma style `widgets/lineedit.svg`).
- [ ] Login screen layout: Plasma Login's greeter QML is compiled into the binary, so only the wallpaper, colours, font and Plasma style are ours.
- [x] Sounds: our own theme "rok" (`artwork/sounds.py`, 28 synthesised glass tones), startup sound on.
- [x] Square 46×32 caption buttons in our GTK apps (`/usr/share/rok/gtk/titlebar.css`). Flatpak GTK apps (e.g. Bazaar) keep libadwaita's round ones.

---

## Release estimate (2026-12-16, after 5 days of work)

Many boxes above are behind the code (e.g. phase 2 trims, `rok-run`, AD, encryption, ROK Glass are done and recorded in PROGRESS/DECISIONS); a pass to tick them is due. What really stands between today and a public release:

| Step | Who | Estimate |
|---|---|---|
| GitHub account/org, CI builds of both variants, cosign signing, `:testing` → `:latest` channel | Alex creates the account and the key (≈1 h), Claude does the rest | 2–4 days after Alex's part |
| NVIDIA variant (`rok-os-nvidia`) built and booted | Claude, Alex tests on the NVIDIA PC | 1 week |
| Installer ISO (both variants), encryption + Secure Boot key at install | Claude; Alex installs on 2–3 real PCs | 1–2 weeks |
| Real-hardware round: games (FPS vs Windows), video decoding, sleep/wake, Wi-Fi/Bluetooth, anti-cheat with ptrace_scope 1, 30 Windows installers (COMPAT.md) | Alex tests, Claude fixes | 2–3 weeks, the main unknown |
| **Public beta (MVP)** | — | **≈ mid/late January 2027** |
| Windows Environment (level 2: VM + RemoteApp, e-signature tokens, ANAF PDFs) | Claude; Alex tests with a Windows licence and a token | 3–4 weeks |
| Business apps list + compat DB page; final name, domain, website (no OSIM) | Alex (names, licences, legal), Claude (tests, pages) | in parallel, 2–4 weeks |
| **1.0** | — | **≈ March 2027** |

Assumptions: Alex can test on real PCs a few evenings a week; no blocker in Bazzite/Fedora updates. The dates move by however long the real-hardware rounds and the GitHub/signing setup wait.
