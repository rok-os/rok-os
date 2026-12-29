# ROK OS — testing

Bug reports from Alex = photo of the screen + output of `rok-selftest`. Every confirmed bug becomes a check here or in `rok-selftest`.

## 1. Test VM on Proxmox (first time)

Claude prepares the commands; Alex pastes them. The VM has no GPU passthrough, so it tests boot, updates, rollback and the look — not games or FPS.

1. Download the Bazzite ISO (KDE, AMD/Intel) from bazzite.gg on the Proxmox host's ISO storage.
2. Create a VM: UEFI (OVMF) with **Secure Boot keys pre-enrolled off** for the first test, q35, 4 cores, 8 GB RAM, 64 GB disk (VirtIO), display VirtIO-GPU.
3. Install Bazzite normally (English, any user name).
4. In the installed system, open Konsole and paste (the image must already be published by CI):

   ```bash
   sudo bootc switch ghcr.io/rok-os/rok-os:testing
   systemctl reboot
   ```

   While the repo is private, the VM needs a GitHub token with `read:packages` once: `sudo podman login ghcr.io` (Claude gives exact steps).
5. After reboot run `rok-selftest` and `bootc status`, send a photo of both.

Signed switch (after `cosign.pub` and the policy file ship in the image): `sudo bootc switch --enforce-container-sigpolicy ghcr.io/rok-os/rok-os:testing`.

## 2. Look checklist (owner goal: superb graphics)

Take a photo or screenshot (Spectacle: PrtSc) of each and send them:

- [ ] Boot: ROK mark + "ROK OS" at the bottom, dark violet background, no Bazzite logo.
- [ ] Login screen: ROK dark wallpaper, text readable.
- [ ] Plasma splash after login: mark fades in, progress bar fills, then the desktop.
- [ ] Desktop (dark): ROK wallpaper with the gem, taskbar at the bottom, pins = browser, files, Bazaar, Settings.
- [ ] Start menu: favourites = browser, Dolphin, Bazaar, Settings, Konsole; Inter font everywhere.
- [ ] System Settings → Colours & Themes → Global Theme "ROK" selected; switch Colours to "ROK Light": wallpaper switches to the light variant; everything readable.
- [ ] Lock screen (Win+L): ROK wallpaper.
- [ ] Konsole: ROK profile (dark violet, Fira Code).
- [ ] System Settings → About this System: ROK logo and "ROK OS".
- [ ] A GTK app (e.g. Bazaar): same font and colours as KDE apps.
- [ ] Nothing in English is missing or shows another language; keyboard layout Romanian can still be added (Settings → Keyboard).

## 3. Update and rollback

- [ ] `sudo bootc upgrade` then reboot: still ROK OS, `bootc status` shows a newer digest.
- [ ] Rollback: in the boot menu pick the previous entry, or `sudo bootc rollback` then reboot: the older image boots.

## 3b. Windows programs (rok-run)

- [x] Double-click a Windows installer (7-Zip x64, 2026-12-12 on VM 111): first run downloads Proton (~2.4 GB with runtime), installs, "7-Zip File Manager" appears in Start with its own icon, opens from Start.
- [x] Windows program windows use ROK Dark colours (not classic grey).
- [ ] An `.msi`, a `.bat`, a desktop `.lnk`; uninstalling removes the Start entry.
- [ ] Game Stores: install Heroic and one Lutris store (Ubisoft Connect), sign-in window opens.

## 3c. Local Hyper-V VM (UEFI + Secure Boot)

Disk: on the build VM `bash tools/make-test-vhdx.sh <key.pub>` → `/var/tmp/rokvm/rok-os.vhdx` (generic UEFI image, test user `tester`/`tester` created on first boot, sshd on with the build key — test only). Copy it to `D:\ROK-VM\`, then in an **Administrator** PowerShell: `powershell -ExecutionPolicy Bypass -File tools\hyperv-test-vm.ps1 -Vhdx D:\ROK-VM\rok-os.vhdx`. Gen 2 VM, Secure Boot (Microsoft UEFI CA), vTPM, 6 vCPU, 8 GB, Default Switch.

- [ ] Boots with Secure Boot on (GRUB "ROK OS", ROK splash, login screen).
- [ ] `rok-selftest`: Secure Boot enabled, TPM present.
- Hyper-V has no 3D acceleration for Linux guests: desktop is software-rendered, games are tested only on real PCs.

## 3c-bis. Firewall (phase 3) — read before updating a test VM

The `rok` zone has no SSH. On an existing test VM run `firewall-cmd --permanent --zone=rok --add-service=ssh` **after** the zone exists and before relying on SSH; on a VM still on an older image, put the same rule in place first or you lose SSH after the update (disks from `tools/make-test-vhdx.sh` do this on first boot).

- `rok-selftest` → `OK Firewall zone rok: dhcpv6-client mdns samba-client kdeconnect steam-streaming steam-lan-transfer` (plus `ssh` on test VMs).
- From another PC: `curl -m5 http://<vm>:8080/` against `python3 -m http.server 8080` on the VM → times out (Fedora's old zone answered 200).
- Android: `waydroid0` in zone `rok-android`; inside Android, `ping 1.1.1.1` and `ping www.bbc.co.uk` work, `nc 192.168.240.1 22` fails. Verified 2026-12-13 on VM 111.

## 3c-ter. Icons

- `kreadconfig6 --file kdeglobals --group Icons --key Theme` → `Papirus-Dark` (Light look: `Papirus-Light`). Dolphin shows violet Papirus folders; Start/taskbar show Papirus app icons. Nothing may look like Microsoft artwork (CLAUDE.md rule).

## 3d. Android apps, welcome screen, weather

Run session commands as the logged-in user with the session environment (`/tmp/senv.sh` built from plasmashell's environ) and through `systemd-run --user`, so polkit sees the active session and child processes are not killed when ssh returns. No keyboard/mouse injection: screenshots with `spectacle -b -n -f` (after `loginctl unlock-sessions` + `kscreen-doctor --dpms on`).

- `.apk`: `systemd-run --user --wait rok-apk ~/Downloads/F-Droid.apk` → exit 0, `waydroid.org.fdroid.fdroid.desktop` visible in Start (system apps have `NoDisplay=true`), `waydroid app launch org.fdroid.fdroid` opens a window. Verified 2026-12-13 (Hyper-V).
- Welcome: `ROK_WELCOME_PAGE=<0-4> rok-welcome` opens a page directly for screenshots; `rok-welcome --first-login` does nothing once `~/.config/rok/welcome-done` exists.
- Installs: `/usr/libexec/rok/rok-install-apps discord` → `~/.local/state/rok/install-status` shows `discord done`, `flatpak list --user` has `dev.vencord.Vesktop` (1 min 46 s on the VM, 2026-12-13).
- Weather: after choosing a city, the panel shows icon + temperature next to the clock in °C.
- Disk: `findmnt -no OPTIONS /var` contains `compress=zstd:1`. Memory: `sysctl vm.swappiness vm.page-cluster` = 100 / 0. `kdeconnectd` not running after login.
- On real hardware: Task Manager Overview shows GPU and temperatures.

## 3e. Performance (compare with Fedora 45 / CachyOS article, 2026-12-13)

As root on the test VM, 4 min after autologin with welcome finished (`~/.config/rok/welcome-done`):
- Idle RAM: `free -m` → "used" (VM 111: 1114 MiB; article Fedora 45: 1608 MiB).
- Boot: `systemd-analyze` (VM 111: 17–18 s).
- Firefox: as the user, `flatpak run org.mozilla.firefox --headless --screenshot ~/Downloads/ff.png https://example.com` timed with `/usr/bin/time -f %e`, once after `echo 3 > /proc/sys/vm/drop_caches` (cold) and 5× warm; the PNG must exist: write it to `~/.var/app/org.mozilla.firefox/ff.png` (always writable by the Flatpak; `~/Downloads` only works when it is the XDG download dir). Run on an SSD — the Hyper-V disk on D: is a hard disk.
- (Until 2026-12-16; Firefox is no longer preinstalled, see §3o item 17.) Fresh install: `flatpak list --system --app` showed `org.mozilla.firefox` a few minutes after the first boot with internet (`rok-flatpak-preinstall.service`).
- `cardwired` inactive with one GPU (`Result: exec-condition`); no `baloo_file`, `gmenudbusmenuproxy`, `kunifiedpush-distributor` processes.

## 3f. Real install layout + restore points (Hyper-V "ROK OS Btrfs")

- Build (Claude, WSL2 on the owner's PC): `wsl -d FedoraLinux-45 -u root -- bash /mnt/c/path/to/rok-os/tools/build-test-disk.sh` → `output/rok-os-btrfs.vhdx`, move to `C:\ROK-VM\Virtual Hard Disks\`. Owner (Administrator): `powershell -ExecutionPolicy Bypass -File C:\path\to\rok-os\tools\hyperv-btrfs-vm.ps1`. IP: `Get-NetNeighbor -InterfaceAlias "vEthernet (Default Switch)"` (Permanent entry, MAC 00-15-5D-…).
- `btrfs subvolume list /sysroot` shows `root`, `var`, `home`; `snapper -c home list` has "First restore point"; `systemctl is-active snapper-timeline.timer` = active.
- As a user: `~/Games`, `~/.cache`, `~/.local/share/Steam` are labelled subvolumes (`ls -Zd`, `stat -c %i` = 256); delete a file after a snapshot and read it back from `/var/home/.snapshots/N/snapshot/$USER/`; another user's folder there is "Permission denied".
- `rok-selftest`: "Restore points on (N kept)", "Previous versions right-click menu in Files".
- Previous versions (owner, real PC or VM window): in Files, right-click a document you changed an hour ago → **Restore previous versions** → the older version is listed → **Open** shows it → **Restore** puts it back and the current one is in the Trash. Right-click a folder → **Open** an old version → a deleted file is there and can be copied out. `~/Games` says "left out on purpose".
- Claude (no input): `systemd-run --user rok-versions <path>` in the session (`/tmp/senv.sh`), screenshot with `spectacle -b -n -f -o file.png`.

## 3g. Device Security (Secure Boot key + disk encryption)

- Claude (VM, no encrypted install yet): LUKS2 on a loop file, `ROK_TEST_LUKS_DEVICE=/dev/loopN /usr/libexec/rok/rok-security-helper status|check|enable|recovery|disable` as root (secrets on stdin); `systemd-cryptsetup attach t1 /dev/loopN - tpm2-device=auto,headless=true` must open it. Window states: `ROK_SECURITY_STATUS="secureboot=off,secureboot_key=missing,encrypted=yes,tpm=yes,…" rok-security` (+ `ROK_SECURITY_STEPS=1` for the steps dialog) + spectacle. Secure Boot on a UEFI VM: `rok-security-helper secureboot-enroll` → status `pending`, then **always** `mokutil --revoke-import; mokutil --timeout 10` (otherwise the VM waits at the MOK screen).
- Owner (real PC installed with "Encrypt my data"): Start → **Device Security** → **Make a recovery key** → save it → **Turn on** (try with and without PIN) → restart: the PC must start without the disk password (or ask only the PIN). Then type the recovery key instead of the password once (press Esc at the PIN prompt) to check it works.

- Owner, Secure Boot (real PC, Secure Boot off at first): Start → **Device Security** → **Prepare** → restart → blue screen: **Enroll MOK** → **Continue** → **Yes** → password `universalblue` → **Reboot** → firmware settings: Secure Boot **Enabled** → ROK OS starts; Device Security shows "Secure Boot is on" and "ROK OS key is enrolled". Photo of each blue screen for the installer guide.

## 3i. Virus protection (ClamAV)

- EICAR test file (harmless): `echo WDVPIVAlQEFQWzRcUFpYNTQoUF4pN0NDKTd9JEVJQ0FSLVNUQU5EQVJELUFOVElWSVJVUy1URVNULUZJTEUhJEgrSCo= | base64 -d > file` (never type it by hand in a shell: `$` gets expanded).
- On demand: `rok-security-helper antivirus ondemand` (or Device Security) → `rok-clamd.socket` + `rok-clamd-idle.timer` active, clamd not running; write EICAR as `~/Downloads/x.exe.part`, rename to `x.exe` → gone from Downloads within ~5 s, line in `~/.local/share/rok/quarantine/index.tsv`, notification. `rok-run` on an EICAR `.exe` → "contains a virus" dialog, not started.
- Always on: `antivirus realtime` → `rok-clamd` + `clamav-clamonacc` active (~1 GB); write + open EICAR in `~/Documents` → moved to `/var/lib/rok-av/quarantine`, notification. Back to `ondemand`/`off` → `systemctl --failed` empty, `getsebool antivirus_can_scan_system` off when off.
- Owner: Start → Device Security → Virus protection → **On demand** → wait for "Virus list updated …" → download the EICAR test file from eicar.org with Firefox → it must disappear with a notification.

## 3j. Updates and app permissions

- `rok-security-helper updates pause 7` → `/etc/rok/updates-paused-until` = today+7; `systemctl start uupd.service` → "Skipped due to 'exec-condition'"; `updates resume` → file gone; `rok-selftest` "Updates" follows.
- After pushing a newer image to the local registry: `rok-security-helper updates now` → `uupd-manual` stages it → Device Security shows "Update ready: restart to finish"; after the restart `bootc status` shows the new version.
- Owner: Device Security → App permissions → **Open** → Firefox → its permissions are listed and can be changed.

## Known test-VM artifacts (not bugs)

- VM 111 (Proxmox, SeaBIOS, disk from `bootc install to-disk`): `bootloader-update.service` fails ("opening EFI dir": no ESP with BIOS boot) and `ublue-os-media-automount.service` fails (`findmnt -s` exits 1: that install writes no `/etc/fstab`). Real installs (UEFI + fstab) do not have them — "ROK OS Btrfs" (image-builder layout) shows no failed units.

## 3h. Windows sandbox (rok-run)

- `rok-run --sandbox-shell bash -c 'ls -A ~; ls ~/.ssh; systemd-run --user true; ps -e | wc -l'` → only allowed folders, no `.ssh`, systemd-run fails, a handful of processes.
- A `.bat` in Documents that `type`s `Z:\var\home\<user>\.ssh\<file>` into Documents → "Path not found" (with `ROK_WINDOWS_SANDBOX=off` it succeeds — shows the protection).
- Writes from Windows to Documents (also when the `.bat`/`.exe` itself is in Documents), Desktop and C: work; a real program (7-Zip) opens and looks right.
- Owner: install a program you use, open/save a file in Documents and Downloads; if a program needs another folder (e.g. a second disk), add its path as one line in `~/.config/rok/windows-folders`.

## 3k. Encrypted disk + TPM unlock + Secure Boot (Hyper-V "ROK OS Encrypted")

- Result 2026-12-15: TPM unlock PASS (boot without key file or typing, no failed units). Secure Boot PASS: MOK enrolled by owner, SB on (template must be set at VM creation; Hyper-V refuses to change it after the vTPM is used), password asked once (PCR 7 changed), TPM re-enrolled, reboot unlocked by itself with SB on, no failed units. Disk script needs a 1 MiB BIOS boot partition (bootupd installs BIOS GRUB too) and must remount / and /boot rw after `bootc install`.

- Disk: `tools/build-test-luks-disk.sh` (WSL, root) → `output/rok-os-luks.vhdx`: ESP, /boot (xfs), LUKS2 → btrfs, password `rok-test-disk`. Copy to `C:\ROK-VM\Virtual Hard Disks\`, then (admin) `tools\hyperv-luks-vm.ps1`.
- Nobody has to type the password on the first boots: TEST ONLY key file `/boot/rok-test.key` + karg `rd.luks.key=<luks-uuid>=/rok-test.key:UUID=<boot-uuid>`.
- TPM test: `printf 'rok-test-disk\n\n' | rok-security-helper enable`; then `rpm-ostree kargs --delete-if-present rd.luks.key=...`, `cryptsetup luksRemoveKey <dev> /boot/rok-test.key`, `rm /boot/rok-test.key`; reboot → must come back by itself (ssh answers) = unlocked by the TPM.
- Secure Boot: `rok-security-helper secureboot-enroll`, reboot, owner does the blue MOK screen (password `universalblue`), then `hyperv-luks-vm.ps1 -SecureBootOn`. PCR 7 changes → password prompt once (expected), re-enroll in Device Security, reboot → unlocks by itself again.

## 4. Real PCs (from phase 5)

AMD, NVIDIA (`rok-os-nvidia`), Intel/laptop: install from the ISO, run sections 2–3, plus games/FPS/video from `docs/PLAN.md` phase 5.

**First real PC (owner 2026-12-16): Alex's desktop.** Hardware: RX 570, Kingston NVMe (Windows C:), two 1 TB HDDs. The laptop is too old for games. The owner wants the install to feel like Windows.
1. **Ventoy stick:** copy `rok-os.iso` to the stick → boot → "Install or try ROK OS" starts the live desktop. Check: GPU driver, both monitors, sound, network.
2. **Try mode:** nothing is written to the disks. Steam login, one small native game (e.g. Half-Life).
3. **Install next to Windows:** in Anaconda, choose "Share disk with other operating system", reclaim space by shrinking a partition, create the user → Install → Finish. Windows must still boot from the boot menu, and BitLocker must not be triggered.
4. **Games:** download fresh in ROK OS; do not run them from the Windows NTFS drives. Test ETS2/ATS (native), CS2, Cyberpunk (Heroic/GOG), Hogwarts (Heroic/Epic), Fallout 4, Overwatch 2. Compare FPS with Windows using the same settings.
5. Send a photo of anything unexpected, plus the `rok-selftest` output.

## 3l. Updates window, restart message, Windows stores, desktop icons (2026-12-15)

- Start → Updates: big state + Check now; after an update is staged: "Restart to finish updating" + Restart now; the corner message appears once (also at next login if not acted on).
- Welcome → Gaming: tick Ubisoft Connect (+ "Put shortcuts on the desktop") → no installer questions; Start menu and desktop get "Ubisoft Connect"; it opens to its sign-in.
- rok-run with an installer that has "Create a desktop icon" ticked → icon on the desktop; uninstall → icon and menu entry gone.

## 3m. Active Directory, Group Policy, RADIUS (2026-12-15)

Test domain: Proxmox VM 112 `rok-ad-test` (Debian 12, Samba 4.22 bpo, `roktest.lan`, 192.0.2.10, FreeRADIUS). Test credentials are not in the repo (Claude's scratchpad). The ROK PC's DNS must point to the DC.
- Start → Work or school → domain, computer name, Administrator + password → Join → Restart. `rok-selftest`: "Company domain roktest.lan".
- Sign in to Plasma as an AD user (new account made in AD works at once); wrong password and disabled account refused; Domain Admin has sudo, normal user not.
- GPO with ROK OS settings (on a Windows admin PC: copy `/usr/share/rok/admx/*` to the Central Store, edit in GPMC). `gpupdate /force` on the ROK PC → "Computer Policy update has completed successfully."; check app installed, SSH only for Domain Admins, USB blocked, antivirus mode, Firefox policy (`flatpak run --command=cat org.mozilla.firefox /app/etc/firefox/policies/policies.json`). Domain user signs in → company .msi installed once, Start menu entry. Unlink the GPO + `gpupdate /force` → everything back as before.
- RADIUS: `eapol_test` PEAP-MSCHAPv2 on the DC (right password SUCCESS, wrong / fake server FAILURE). Domain user gets "Company Wi-Fi" / "Company network (802.1X)" profiles (PEAP, MSCHAPv2, CA + server name).

## 3n. Remote Desktop policy, Welcome apps, night restart (2026-12-15)

1. **Remote Desktop (GPO "ROK OS > Remote > Allow Remote Desktop")**: `gpupdate /force` → `rok-policy-apply: Remote Desktop on`, port 3389/tcp open in zone `rok`, `app-org.kde.krdpserver.service` active for the signed-in user. From another PC: `mstsc` (or `sdl-freerdp /v:<pc> /u:<user> /p:<domain password> /cert:ignore`) → the user's desktop. Wrong password → refused (`pam_sss(login:auth): authentication failure`). Remove the value from the GPO, `gpupdate /force` → `Remote Desktop off`, port closed, KRdp stopped, `SystemUserEnabled=false`. **Result 2026-12-15 (Hyper-V VM, Samba AD): all PASS.** KRdp uses PAM service `login`.
2. **Welcome → Browser**: Firefox switch can be turned off once another browser is on (all off → Firefox comes back on with a note). Off → `~/.local/share/applications/org.mozilla.firefox.desktop` with `NoDisplay=true`; on again → removed. **PASS.**
3. **Welcome → Apps for every day**: screenshot checked. `rok-install-apps --firefox hide m365 okular` → both `done`, Microsoft 365 Start-menu entry, `xdg-mime query default application/pdf` = `org.kde.okular.desktop`. **PASS.**
4. **Night restart** (`rok-update-restart`, timer 05:00 + up to 20 min, not persistent): dry runs with `ROK_UPDATE_RESTART_DRYRUN=1 ROK_UPDATE_RESTART_STAGED=/etc/os-release`: user session active → "session in use"; locked → "restarting"; SSH session open → "remote session open"; switched off in Updates → "switched off". Encrypted disk without TPM unlock and laptops on battery are skipped by design. **PASS.** Updates window screenshot with the switch checked.
5. **Updates › Turn off / Turn on**: helper `updates auto off` → `updates_auto=off`, `rok-updates-allowed` exits 1 ("switched off"), selftest WARN, window shows "Automatic updates are off" + "Turn on" (screenshot checked); `auto on` → gate exits 0. **PASS.**
6. **Work or school opens without a password**: `pkcheck --action-id org.rokos.security --process <plasmashell pid> --detail command_line "/usr/libexec/rok/rok-security-helper domain status"` → 0; `... domain leave` → 2 (needs auth). Owner confirmed the page now opens. **PASS.**
7. **Rokit Suite built in** (image fcf1ac1, Hyper-V VM): `rpm -q rokit` = 0.5.0; Start menu entries `ro.rokit.Mail/Docs/Sheets.desktop` (package's own "Rokit" hidden); `xdg-mime query default` for .docx → `ro.rokit.Docs.desktop`, .xlsx → `ro.rokit.Sheets.desktop`; `xdg-open ~/01-basic.xlsx` → `rokit-desktop --app=sheets <file>` opens the workbook in Sheets (screenshot checked: formulas, formats); a .docx opens in Docs (table, header, Romanian diacritics). Selftest "Rokit Suite 0.5.0 (Mail, Docs, Sheets)". **PASS.**

## 3o. ROK Glass look (2026-12-15)

1. New user, first login: the taskbar floats above the screen edge, with rounded corners and a thin violet→cyan line on top.
   - Weather is on the left; Start and the pinned apps are in the middle.
   - The tray and the clock (time above the date) are on the right.
2. Open Dolphin:
   - its taskbar icon gets a short violet→cyan line under it and a lighter plate behind it;
   - apps that are open but not active have a short grey line.
3. Window title bar:
   - the app icon is on the left; wide minimise, maximise and close buttons are on the right;
   - close turns red on hover;
   - the active window has the glow line on top; inactive windows don't.
4. Maximise a window: the taskbar joins the screen edge and becomes opaque.
5. Start menu: it opens centred above the button, rounded and see-through.
6. Welcome > Look > Light: the colours, the icons **and the window borders** (ROK-Light) all switch to light. Then switch back to Dark.
7. Konsole shows no "Welcome to Bazzite" banner. `rok-selftest` shows `Look: ROK Glass`.

2026-12-15, VM 111: items 1–3, 5 and 6 pass by screenshot. The theme was installed per user, before the image build.
8. Update a PC that was set up before ROK Glass. After the next login:
   - the window borders are ROK and the taskbar is the new one, with the same pinned apps;
   - `~/.local/state/rok/look-update.log` says "taskbar replaced";
   - a taskbar the user had changed says "kept".

   2026-12-15, VM 111: the kdedefaults part passed (borders switched from Breeze to ROK-Dark).
   Hyper-V "ROK OS Encrypted", domain user alex, update from fcf1ac1 to the PC build d79cd38: the log said "taskbar replaced"; borders ROK-Dark; no Bazzite banner. The pins were lost until a plasmashell restart, because readConfig returns a string. Fixed by splitting it into a list. Retest on an old-style taskbar: the pins (Firefox, Terminal) are kept and shown at once (PASS).
9. Apps (Kvantum ROK Glass): open KFind and a `kdialog --checklist`.
   - Buttons and fields are rounded; the focused field and the active tab have the violet→cyan line.
   - Ticked boxes use the gradient.
   - No bright squares or seams in popup corners.
10. Start > Appearance: Light, then Dark, switches the taskbar, the window borders and the apps. Apps opened afterwards use the new style.
11. ROK Start (click Start or press Meta):
    - search box at the top; "Pinned" grid; "All apps ›" opens the A–Z list with letter headings;
    - "Recommended" shows recent files;
    - the user name is at the bottom; the power button reveals Lock, Log out, Sleep, Restart and Shut down.

2026-12-15, Hyper-V VM (user overlay before the image build): items 9, 10 and 11 pass by screenshot (Pinned, All apps, light and dark). Search and power were not clicked (no input injection).
2026-12-15, image 1885a6e (PC build, 3 min), Hyper-V VM with a ROK Glass 1 user (Kickoff taskbar, no Kvantum, look-version 2). After the update and reboot:
- the log shows "Kvantum theme ROKGlassDark" and "taskbar replaced";
- ROK Start is in the taskbar, with the pins kept (Firefox, Dolphin, Konsole);
- KFind uses Kvantum; selftest shows `Look: ROK Glass` (PASS).
12. Lock the screen (Meta+L):
    - while idle it shows the ROK clock: large thin time, "Tuesday, December 15" and a violet→cyan line;
    - any key blurs the wallpaper and shows the avatar, the rounded password field with the light line, and Sleep and Switch User.
    - Test without keys: `kscreenlocker_greet --testing`, with `rokTestShowPrompt=true` in kscreenlockerrc `[Greeter][LnF][General]`.
13. Log out: the login screen uses the ROK wallpaper and a rounded password field.

2026-12-15, Hyper-V VM (patched by hand, same commands as 25-desktop.sh §7): item 12 passes both ways. The real login screen was not seen (autologin; test mode has no wallpaper).
Image 44d9954 (PC build): the lock screen prompt with the ROK clock and the glow field, taken straight from the image (no hand patch); no new failed units (PASS).
14. Sounds: log in with speakers on, you hear the ROK startup chime (rising glass notes). Plug in a USB stick: a short rising two-note sound. Volume keys: a soft tick. `rok-selftest` shows "Sounds ROK".
    - Files: `/usr/share/sounds/rok/stereo/*.oga`; preview on any PC: `python3 artwork/sounds.py --wav DIR`.
15. Start > Appearance (and Welcome, Device Security): the title bar is 32 px with square buttons on the right; Close turns rose on hover.

2026-12-16, Hyper-V VM (usr-overlay before the image build): item 15 passes by screenshot (hover forced in a test copy of the CSS). Item 14 cannot be heard in the VM (no audio device); the owner listens to the WAV previews.
16. Taskbar: full width; Start and the pinned apps are at the left, weather, tray and clock at the right; still full width after `systemctl --user restart plasma-plasmashell`. After an update an untouched centred bar moves left by itself (rok-look-update v4), pins kept.

2026-12-16, Hyper-V VM: item 16 passes by screenshot (layout applied with evaluateScript before the build). Image b29b49b: `rok-selftest` shows "Look ROK Glass" and "Sounds ROK"; gtk-sound-theme-name=rok; idle RAM 1226 MiB.
Test tip: launch apps with the plasmashell environment (`/proc/<pid>/environ`), otherwise XDG_CONFIG_DIRS (kdedefaults) is missing and Qt apps fall back to Breeze.
17. Welcome > Browser: no browser is switched on; Next is greyed out with "Pick at least one browser to go on."; switch one on → Next works and that browser is installed (Done page). Fresh install: `flatpak list --app` shows no Firefox before Welcome.
18. Weather with Bucharest (BBC id 683506): the taskbar shows a weather icon (not a question mark) and the temperature; the tooltip is like "Thick Cloud, -1 °C", never "null".
19. Welcome > Weather > Detect my location on a PC without Wi-Fi: an "Approximate location" note, nothing chosen until the user clicks a place.
20. Round 3: `systemctl is-active ds-inhibit systemd-homed rpc-gssd gssproxy` → all inactive (ds-inhibit becomes active once a PlayStation controller is plugged in); `sysctl kernel.yama.ptrace_scope` = 1; `resolvectl status` shows `-LLMNR`; `free -m` used lower than 1226 MiB on the Hyper-V VM.

2026-12-16, Hyper-V VM (usr-overlay before the build): items 16, 17 (screen) and 18 pass by screenshot. Item 19 needs a click (no input injection).
21. Taskbar on the bottom edge (not floating) for new users; after an update an untouched floating ROK bar is replaced with the pins **and the weather city** kept (`~/.local/state/rok/look-update.log`: "taskbar replaced").

2026-12-16, image b89fb7e on the Hyper-V VM: item 20 passes (ds-inhibit, systemd-homed, rpc-gssd, gssproxy inactive; ptrace_scope 1, kptr_restrict 1, accept_redirects 0; `-LLMNR`; no failed units; 0 world-writable files in /etc); idle RAM 1204–1206 MiB. Item 21: migration v5 from the image replaced the bar; the weather-keeping fix was then tested by running the new script by hand (city kept, bar on the edge).


## 3p. Installer ISO (2026-12-16)

Build: `tools/pc-build.sh`, then `wsl -d FedoraLinux-45 -u root -- bash /mnt/c/path/to/rok-os/tools/build-iso.sh` → `output\rok-os.iso` (release) and `output\rok-os-TEST.iso` (automatic test install). VM: `tools/hyperv-iso-vm.ps1` as Administrator.

1. TEST ISO in the VM, Secure Boot off: boots without any key press, installs on its own, restarts into ROK OS; ssh `root@<vm>` works with the build key; `bootc status` shows `localhost:5000/rok-os:testing`; `lsblk -f` shows btrfs root, `bazzite_xboot` boot partition; Welcome appears at the first sign-in of `tester`.
2. Release ISO, Secure Boot **on** (`-Iso ...\rok-os.iso -SecureBoot On`): GRUB menu "Install ROK OS" / "Try ROK OS (nothing on this PC is changed)" / "Install ROK OS (safe graphics)", the first one starts after 5 s; the Secure Boot note appears (Restart / Install now), then the installer opens by itself, maximized; no Steam window, screen does not lock. Close the installer → the welcome dialog offers it again. "Try" entry: live desktop with the "Welcome to ROK OS" dialog and the "Install ROK OS" icon (2026-12-27).
3. Installer: English, no root-password or network page, Btrfs suggested; "Encrypt my data" offered. After install: the dialog "One more step at the next start" explains the blue screen.
4. First start: blue MOK screen → Enroll MOK → Continue → Yes → `universalblue` → Reboot; ROK OS starts with Secure Boot on (`mokutil --sb-state` = enabled; Device Security shows the key as trusted).
5. `bootc status` on the installed PC: booted image `ghcr.io/rok-os/rok-os:testing` (not containers-storage).
6. With a BitLocker partition on the disk: the BitLocker warning appears before partitioning.
7. VM with **4 GB RAM**: the install passes "Software installation" (no `no space left on device`); `/tmp/rok-install-logs/var-tmp.log` shows `/var/tmp on /mnt/sysroot` (or sysimage); after install the target has no `.rok-install-tmp` folder (2026-12-27).
   **VM 2026-12-27 (QEMU/KVM, 4 GB, SB off, stick ISO with the /var/tmp and /mnt fixes): passes end to end.** Install ~48 min (ISO read from USB through WSL), reboot → ROK splash → sign-in → Welcome. Installed check: 1.4 GB RAM used with Welcome + Konsole open, 29 system services, boot 28 s, no failed units; SELinux enforcing, firewall zone `rok` active, only localhost ports + mDNS, sshd off, NTSYNC, zram zstd, BBR, `max_map_count` high, `rok-selftest` no errors. Open: updates use `ostree-unverified-registry` (no ROK cosign key yet).
8. **Ventoy stick** (owner's way of booting, 2026-12-28): copy the ISO to a stick made with the latest Ventoy, boot it in "normal mode". The live system must reach the installer, not dracut emergency mode (`/dev/ventoy does not exist`, `cp: can't create '/lib/dracut/hooks/...'`). In the VM: `vm.sh ventoy nosb` boots a Ventoy disk image as a USB stick.
   **2026-12-28:** Ventoy 1.1.16 (owner's stick) fails with the ISO as built; Ventoy 1.1.18+ ("Fix Fedora 45 beta boot issue") boots it. The link inside the initramfs zstd stream (`initrd-ventoy-link.py`) is for older Ventoy versions — test it with Ventoy 1.1.16.
9. Installer pages (2026-12-28): Welcome → Installation method → Storage configuration → Create account → Review; **no Date and time page**. While copying, the progress text reads "Copying ROK OS to your disk. This takes 10 to 40 minutes, please wait…", never `localhost/rok-os:testing`. The last page has no Fedora feedback QR code.
10. Installed system: Welcome → "Where are you?" → type "Bucharest" → Next: `timedatectl` shows `Europe/Bucharest` with no password asked, the taskbar clock shows local time. Start → "Remote Desktop Connection" is there without ticking it in Welcome.
11. Welcome (2026-12-28), laptop without a cable: "Connect to the internet" lists the Wi-Fi networks; click yours, type a wrong password → "The password is wrong", type the right one → "Connected to …" and Next. On "Where are you?": "Detect my location" with Wi-Fi on finds the city (not only a 25 km guess); unplugged and no Wi-Fi it says "No internet connection". The "Date and time" row shows today as 28/12/2026 14:30 by default; after Next the taskbar clock shows DD/MM/YYYY and 24 h, File Explorer after sign-out/in.

## 3q. Windows Environment (2026-12-16)

Needs `/dev/kvm` (real PC with SVM/VT-x on, or the Hyper-V VM from `hyperv-iso-vm.ps1`, which has nested virtualisation).

1. Start > Windows Environment: page "Before you start" (disk, memory, licence, privacy); without `/dev/kvm` the BIOS message shows and Set up is greyed out.
2. Set up (Windows 11 Pro, 4 GB): "Installing Windows" page with the installer's progress line; 20–60 min later a "Windows is ready" notification.
3. `ss -tlnp | grep -E '3389|8006'` shows only 127.0.0.1; `ps -ef | grep xfreerdp` shows no password.
4. Open Windows desktop: a window with the Windows desktop; Documents, Downloads and Desktop are visible in Windows under the "Shared" folder; nothing else of the home folder.
5. Install a program inside Windows (e.g. Adobe Acrobat Reader), sign out of Windows/close the window, open the window again: the program is listed and in the Start menu (Windows programs); clicking it opens only that program as a window (RemoteApp).
6. Close all Windows windows: after 15–20 min a notification "Windows Environment stopped. 4 GB of memory is free again."; `podman ps` empty. Opening a Windows program starts it again.
7. Token (Alex, real PC): plug in the e-signature token, switch it on under "USB devices for Windows", restart Windows; the token's Windows driver sees it; sign an ANAF PDF in Adobe Reader.
8. Remove: asks first; afterwards `~/.local/share/rok/winenv` is gone, Documents untouched.
9. `rok-selftest` shows the "Windows Environment" line.

## 3o. Windows programs, round 2 (2026-12-16): Fedora Wine, shared session, known installers

1. Double-click `Telegram`/`Zoom`/`Foxit` installers → Next… Finish → icon on the desktop → it opens (Fedora Wine; these failed on Proton 11). **VM 2026-12-17, image bdc10cc: Zoom passes end to end (silent install, 1 menu + 1 desktop icon, opens from the icon, no Mono prompt). Foxit opens. Telegram window stays white.**
2. Open two Windows programs at once (e.g. Notepad++ and 7-Zip) → `pgrep -c wineserver` prints 1. **VM 2026-12-17: passes.** Close both → about 30 s later `~/.local/share/rok/windows/.rok-session/pid` is gone and the log shows "Windows session ended".
3. Double-click `AcroRdr…exe` → question "runs in the Windows Environment" → [Install in Windows Environment] → Adobe's own installer window (Next, Finish) → new desktop icon → it opens as a window. Without a Windows Environment: the set-up window opens.
4. Double-click `SpotifySetup.exe` → "Install from Software" opens the Spotify page in Software (one click). "Use the Windows version" runs it with Wine and is remembered (no question next time).
5. A Windows installer that needs .NET (Slack) installs without a ".NET Framework" error (wine-mono).

## 3p. Ctrl+Alt+Del, Start right-click, date and time formats (2026-12-16)

- Ctrl+Alt+Del (in Hyper-V: Action → Ctrl+Alt+Delete, or Ctrl+Alt+End; sign out and in once after an update) → dimmed full screen with Lock, Switch user, Sign out, Change a password, Task Manager, Cancel and power. **Owner: works (2026-12-16).**
- Change a password: local account, then an AD account (domain policy: a too-short password is refused with the domain's message). **Result 2026-12-17 (AD user alex, Hyper-V VM): PASS** — too short refused, valid accepted; failure text now shows the reason (BAD PASSWORD / server message).
- Right-click Start → Task Manager, Settings, File Explorer, Terminal, System information, Security options.
- Start → "Date and time formats" → type `dd.MM.yyyy` and `HH:mm:ss` → the preview matches → Apply → the taskbar clock shows them.

### 3q. Install window for Linux programs (rok-install) — 2026-12-17
1. Double-click a downloaded `.AppImage` (LocalSend) → Install window: name, size, "Where it goes", "What it can access", **Get it from Software** offered (Flathub `org.localsend.localsend_app`). **PASS (VM, widget check; screenshot pending — VM display had no output while the console was closed).**
2. Install → `~/Applications/LocalSend.AppImage`, Start entry with the app's own icon, desktop icon. Open the file again → "already installed", Open / Remove. Remove → file, entries and icon gone. **PASS (VM).**
3. `.rpm` / `.deb` (gnome-mines): name, version, publisher, size, desktop id read; Software offers `org.gnome.Mines`. **PASS.**
4. `.rpm` (gnome-mines) as domain user alex: box created (`--no-entry`), installed, exported by full desktop path (distrobox-export does not find reverse-DNS names), Start + desktop entry "Mines" (the "(on rok-fedora)" suffix removed), started from the entry (gnome-mines running in the box), Remove uninstalls it. **PASS (VM)** after the subuid fix.
   `.deb`: LocalSend (Ubuntu build) → `rok-ubuntu`, entry "LocalSend", started from the entry, Remove (`apt-get purge --autoremove`) leaves nothing. **PASS (VM).** A Debian-unstable .deb (gnome-mines 50) fails on dependencies → the window says it was made for a different Linux version and suggests AppImage/Flatpak/an Ubuntu 24.04 build. **PASS.**
6. `.flatpakref` (Flathub Mines) as domain user alex: window shows "Mines", From Flathub; install (--user) 138 s incl. GNOME runtime, desktop icon; Remove uninstalls it. **PASS (VM).** Admin (wheel) path uses --system: not yet run.
8. New formats (VM, domain user alex): `.tar.gz` LocalSend (flat layout) and `.snap` LocalSend unpacked, started, removed; `.pkg.tar.zst` gnome-mines in `rok-arch` (83 s incl. box) started, removed; `.sh` test installer → its Start entry put on the desktop; plain `.tar.gz` → Ark. **PASS.** `.flatpak` bundle: not tested (no sample).
7. Options and Finish: "Put an icon on the desktop" off → only the Start entry; Finish page with "Open LocalSend now" ticked. **PASS (VM, widget check).**
5. As a standard domain user: no admin password asked at any step. **PASS** for 1–3.

### 3r. Games run with Proton (2026-12-17)
- `is_game` on Alex's PC executables: games WoW/Freelancer/ETS2/Nioh 3/NFS/Revolt → game; VS Code/Discord/Chrome/Firefox/OBS/7-Zip/Notepad → program. **PASS.**
- VM: `rok-run ~/Games/wowtest/Wow.exe` → log "game detected: Proton, ~/.local/share/rok/games", umu-run started. **PASS.** Real FPS test on Alex's PC (phase 5).
- Files right-click on an .exe → "Run as a game" → Proton. TODO (visual).
- Game mode (`rok-game-boost`): from the user session, a running game → `ActiveProfile` performance / TuneD `throughput-performance-bazzite`; game ends → balanced. **PASS (VM 2026-12-18).** On a laptop on battery: no change (TODO on real laptop).

### 3s. Steam: Windows games without settings (2026-12-18)
- New user, Steam opened for the first time → Steam > Settings > Compatibility: "Enable Steam Play for all other titles" is on, "Proton Experimental". **PASS (config, VM 2026-12-18)**; the Settings screen itself needs a signed-in Steam (Alex, real PC).
- A Windows-only game (Mass Effect) shows **Install** (not "not available on your platform"), installs, Steam downloads Proton Experimental, the game starts. **TODO (Alex, real PC).**
- Turn Steam Play off, close and reopen Steam → it stays off (ROK OS does not turn it back on). **PASS (unit test).**
- `rok-selftest` → "Steam Play: on (proton_experimental)".
- Game mode for Steam games: start a game from Steam → profile `performance` while it runs, `balanced` after; the watcher ends with Steam. **PASS (VM, fake reaper, 2026-12-18)**; real game on Alex's PC TODO.
- Anti-cheat notice: start a game from `anticheat-blocked.tsv` → notification "<game> may not start … use Windows"; other games → no notice. **PASS (VM, fake launches, 2026-12-18).**

### 3t. GOG window (rok-gog) — 2026-12-19
- Start → GOG → GOG's sign-in page inside the window. **PASS (VM, page loads).**
- Sign in (with 2FA code if asked) → library with covers. **PASS (VM 2026-12-19, Alex's account: 8 games incl. Cyberpunk 2077).**
- Install a small game → progress → "Preparing the game for Windows…" → "<game> is ready"; Start + desktop icon. **PASS (VM 2026-12-19: Jedi Outcast 606 MB in 1.4 min; GOG script interpreter + DirectX 9.0c via rok-run/Proton, exit 0; umu id umu-6030).**
- Play from the icon → game starts (Proton), Performance profile while it runs. **PASS (VM: jk2sp.exe on GE-Proton11-19 in the sandbox, balanced → performance → balanced); picture/FPS on the real PC TODO.**
- Cyberpunk 2077 on the real PC: install (~70 GB), play, compare FPS with Windows. **TODO (Alex).**
- Uninstall from the ⋮ menu → folder, Start and desktop icons gone. **TODO.**

## 3r. Signed updates (2026-12-27)

1. `cosign verify --key cosign.pub ghcr.io/rok-os/rok-os:testing` (and `-nvidia`): "The signatures were verified"; works without a GitHub login (packages public). **2026-12-27: passes.**
2. Fresh install from an ISO made after 2026-12-27: `rpm-ostree status` shows `ostree-image-signed:docker://ghcr.io/rok-os/rok-os:testing`; `rok-selftest` → OK "Signed updates". **VM 2026-12-28, stick `ROK-OS.iso` (sha256 c55cef70…): passes.**
3. PC installed earlier (unverified): `sudo bootc switch ghcr.io/rok-os/rok-os:testing`, restart → `rok-signed-updates.service` stages the same image with the signature check (only the signature is downloaded); after the next start `rpm-ostree status` shows `ostree-image-signed:`. **VM 2026-12-27: update from GitHub (6.5 GB first time) boots; manual `bootc switch --enforce-container-sigpolicy` verifies the signature and stages it. The first service version used `--mutate-in-place` and failed (read-only /sysroot); fixed. Then a normal `bootc upgrade` to the next build: 5 of 128 layers (1.6 GB) downloaded, `ostree-image-signed`, boots; `rok-selftest` OK "Signed updates", no failed services.**
4. Negative: on an installed PC, `podman pull ghcr.io/rok-os/<an image pushed without a signature>` fails with "A signature was required"; the same for `bootc switch` to it.

## 3s. Remote Desktop settings (2026-12-28)

1. Start › Remote Desktop settings: switch off; `firewall-cmd --zone=rok --list-rich-rules` has no 3389; `rok-selftest` → OK "Remote Desktop off".
2. Turn on → administrator password → address and user name shown; `ss -tln` has :3389; six rich rules, runtime and `--permanent`. Cancel the password → stays off.
3. From another PC on the network (`mstsc`, or `sdl-freerdp /v:<pc> /u:<user>`): the desktop shows with no question on the PC; after about 5 s the PC shows "Someone is connected to this PC". Wrong password or another user name → refused.
4. "Disconnect and turn off" → session ends, port closed, rules gone, no password asked. Restart with it on → on again after sign-in.
5. Windows Environment and Remote Desktop on at the same time: both work.
6. **Welcome › Connect to the internet, PC with a cable only:** "Network cable: Connected" and no Wi-Fi list; pull the cable → "Not plugged in" within 3 s and the button says Skip; plug it in → Connected, Next. 2026-12-28: the four states were rendered with simulated adapters.
7. **VM 2026-12-28, ISO 79d516af… (image 47b388c):** boots from Ventoy 1.1.16, 5 installer pages, no QR; install, restart, sign-in, Welcome. Items 1-3 pass with FreeRDP (off: not reachable; wrong password refused; picture and a remote click work; no question on the PC). Item 4: ends the session, but took about 10 s and old "connected" messages stayed on screen (fixed, see 8). Item 6 with a real virtual cable: passes, up to about 10 s delay after unplugging. Not tested: restart with it on, item 5, Wi-Fi.
8. **VM 2026-12-29, fixed scripts put on the installed system (bootc usr-overlay):** back on by itself after restart and sign-in; the message leaves the screen when the other PC leaves (within 5 s), after "Disconnect and turn off" (other PC out in about 1.5 s) and when it is turned off from the settings script. Windows Environment: all four FreeRDP call forms are accepted by FreeRDP 3.34 (before, every one was refused); not tested with a real Windows container.
