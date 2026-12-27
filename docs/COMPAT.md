# Windows program compatibility

What works on ROK OS, at which level, and how it was tested.

- **Level 1:** the program runs directly on ROK OS (Wine/Proton via `rok-run`, double-click the installer).
- **Level 2:** the program runs in the **Windows Environment** (a real Windows in the background, your own licence; its windows open like normal windows).
- **No:** does not work yet; an alternative is listed.

## How the tests run

- VM `ROK-TEST01` (Hyper-V on the owner's PC, no GPU), image `testing.20261216-fad438f`, GE-Proton 11-19 through umu-launcher 1.4.4, one shared prefix (`~/.local/share/rok/windows`), as a normal user. No keyboard or mouse input is injected.
- Installers come from the official URLs in the winget-pkgs manifests (`tools/compat/resolve.py`), with the manifest's silent switch.
- `tools/compat/run-tests.sh`: install with `rok-run` (timeout 15 min) → Start-menu entries imported → first new entry started → screenshot after 45 s → process check → closed.
- Results: `~/compat-results/results.tsv` and one screenshot per app (VM). "Works" means installed, a Start-menu entry appeared, and the program window was on screen.

## Results — home and office programs (2026-12-16)

| Program | Version | Level | Result | Notes |
|---|---|---|---|---|
| 7-Zip | 26.06 | 1 | Works | |
| Notepad++ | 8.9.9.1 | 1 | Works | |
| VLC | 3.0.24 | 1 | Works | ROK OS also has a native video player |
| WinRAR | 7.30 | 1 | Works | |
| Audacity | 4.0.2 | 1 | Works | |
| PuTTY | 0.85 | 1 | Works | |
| WinSCP | 6.7.2 | 1 | Works | |
| Inkscape | 1.4.4 | 1 | Works, with a flaw | Interface text renders badly (font issue under Wine); the native Linux Inkscape is better |
| SumatraPDF | 3.6.1 | 1 | Works | |
| KeePass | 2.62 | 1 | Works | |
| Everything | 1.4.1 | 1 | Works | |
| CPU-Z | 3.02 | 1 | Works | Shows the VM's virtual hardware |
| TeamViewer | 15.84 | 1 | Works | Installer starts TeamViewer at the end and waits for it to close |
| Zoom Workplace | 7.2.5 | Native | No (level 1) | Installs, but stops at start: Wine lacks `SetThreadpoolTimerEx`. Use Zoom from Software (Flathub, native) |
| Telegram | 7.5.3 | Native | No (level 1) | Installs, but stops at start: Wine lacks `mscms.WcsCreateIccProfile` (Qt 6 colour management). Use Telegram from Software (Flathub, native) |
| Firefox (Windows) | 162.0 | 1 | Works | |
| Google Chrome | 159 | 1 | Works | Installer reports code 91 but Chrome starts |
| LibreOffice | 26.8.3 | 1 | Works | |
| Git for Windows | 2.56 | Native | No (level 1) | Installs; Git Bash exits at start (code 4). Git is part of ROK OS (native) |
| Python 3.13 | 3.13.17 | 1 | Works | Python is also part of ROK OS (native) |
| Total Commander | 11.58 | 1 | Works | |
| Greenshot | 1.3.328 | 1 | Works | Installer starts the program at the end |
| ShareX | 22.5.0 | 1 | Works | Installer starts the program at the end |
| Eclipse Temurin JRE 21 | 21.0.13 | 1 | Installs | Runtime, no window of its own (needed by Java programs) |
| VC++ Redistributable | 14.52 | 1 | Installs | Runtime, no window |
| IrfanView | 4.76 | 1 | Works | Needs `/silent /group=1 /desktop=1 /allusers=1` (winget's `/silent` alone makes no shortcuts) |
| Discord | 1.0.9274 | 1 | Works | Installer starts Discord at the end; desktop icon is blank (shortcut points at Squirrel's Update.exe). Vesktop (native) in Software is lighter |
| AnyDesk | 9.8.5 | 1 | Works (portable) | Runs straight from the downloaded file; `--install --silent` waits for a window and never finishes. Native AnyDesk exists for Linux |
| Paint.NET | 5.2.1 | 2 | No (level 1) | Installer exits with code 5 (access denied) with `/auto`, nothing installed. Pinta/Krita (native) in Software |
| Foxit PDF Reader | 2026.2 | 2 | No (level 1) | Installer stops with code 67 after copying only the WebView folder (needs Microsoft WebView2) |
| Adobe Acrobat Reader | 26.003 | 2 | No (level 1) | 64-bit and 32-bit installers stop with code 67: Windows Installer crashes in Adobe's own setup step. Needed for ANAF XFA forms → Windows Environment |

**Level 1: 25 of 31 work** (81%; 23 programs with a window + 2 runtimes). 3 install but stop at start (Telegram, Zoom, Git Bash; all have native versions), 3 do not install (Adobe Reader, Foxit: Windows Environment; Paint.NET: native alternative or Windows Environment).

## Romanian business software

Status: **list**, tests pending. Level 2 needs the Windows Environment (written 2026-12-16, needs a VM with nested virtualisation to test).

| Program | What it is | Expected level | How to test | Status |
|---|---|---|---|---|
| SAGA C / SAGA PS | Accounting, payroll (Firebird database) | 1, else 2; web version native | The installer kit is behind a sign-in on sagasoft.ro (its helper files are public: Firebird 3 client/server, VC++ 2010/2015 x86, .NET 4.6, MSXML3). SAGA also has an online version in the browser (native on ROK OS). Test: create a company, issue an invoice, print to PDF | No account (owner 2026-12-16). Next: test its public helper files (Firebird 3, VC++ 2010/2015, .NET 4.6, MSXML3) under Wine 12; a free sagasoft.ro account would allow the real test |
| WinMentor / WinMentor Enterprise | Accounting, ERP | 2 (Delphi + Firebird/Oracle client, network licence) | Needs a licence or demo from the vendor | Needs a demo (Alex) |
| Ciel (Contabilitate, Gestiune) | Accounting | 2 (.NET + SQL Server Express) | Trial from the vendor | To test |
| Nexus ERP | ERP | 2 (SQL Server) | Needs a demo | Needs a demo (Alex) |
| Charisma ERP | ERP (Teamnet) | 2 | Client licence only | Not testable (no licence, owner 2026-12-16): Windows Environment |
| Scala | ERP | 2 | Client licence only | Not testable (no licence, owner 2026-12-16): Windows Environment |
| DUKIntegrator | ANAF declaration validator (Java) | Native (Linux Java) | `dist_javaInclus20200203.zip` from static.anaf.ro/static/DUKIntegrator, Temurin 21 JRE (Linux) | **Works** (2026-12-16): window opens (v1.4.17.3, D112 validator J6.1.6), command-line `-v D112` validation gives ANAF's error report. Start with `-d`: without it the program closes during its own update check. The zip's bundled `jre6` is for Windows; ROK OS needs a Java runtime (not in the image yet: offer it in Software). Signing with a token not tested yet |
| ANAF PDF forms (D112, D300, D394, …) | XFA PDF forms | 2 (Adobe Reader) | Open, fill, validate, sign, save in Adobe Reader in the Windows Environment | To test (blocked: Adobe level 1 fails) |
| SPV (ANAF), e-Factura, REGES Online | Web portals | Native (browser) | Firefox/Chrome from Software; certificate login needs the token in the browser | To test with a token (Alex) |
| e-signature tokens (certSIGN, DigiSign, Trans Sped, AlfaSign) | Qualified certificates on USB tokens | Native for the browser (PKCS#11 + pcscd), 2 for Adobe signing | Token middleware for Linux where the vendor has it; else pass the token to the Windows Environment (USB button) | To test with a token (Alex) |

udev rule `70-rok-esign-tokens.rules` gives the signed-in user access to tokens from SafeNet, Gemalto, Feitian, Bit4id, Watchdata, ACS and Identiv/SCM (vendors used by Romanian CAs). `pcscd.socket` is on in the image.

## What a VM cannot test

GPU games and FPS, video decoding on the real GPU, Wi-Fi and Bluetooth, sleep/wake, anti-cheat: these need Alex's real PCs (TESTING.md, real-hardware round).

## Programs whose Windows installer cannot work under Wine (2026-12-16)

| Program | Why | What ROK OS offers |
|---|---|---|
| WhatsApp | Windows app is Microsoft Store only (MSIX) | **WhatsApp for Android** (`.apk`, double-click → Android apps, Waydroid built in; link it as a companion device) or **ZapZap** (Flathub, open source, the official WhatsApp Web in its own window, tray + notifications). Waydroid test in the VM pending |
| Microsoft Teams (new) | MSIX only | Teams in the browser as an app (Start entry, notifications); Windows Environment for the desktop app |
| Microsoft 365 (Word, Excel, PowerPoint, Outlook) | Click-to-Run installer does not run under Wine | Office on the web (free, in the browser), LibreOffice (native), or the real Office desktop in the **Windows Environment** with the user's licence |
| FortiClient VPN | not needed | Fortinet SSL VPN in Settings > Network (OpenConnect plugin); FortiClient VPN for Linux from Fortinet also exists |
| UniFi VPN | not needed | WireGuard, OpenVPN and L2TP in Settings > Network |
| Remote help: AnyDesk, TeamViewer, RustDesk | work at level 1 (Windows) and all three have native Linux apps | native apps preferred (they can control the Wayland desktop) |

## Round 2 (2026-12-16, Wine 12, in progress)

36 more programs, ordered by how widely used they are (`tools/compat/apps2.txt`): Steam, Spotify, OBS, Epic, Brave, Opera, Thunderbird, Viber, Signal, Slack, EA app, Battle.net, Ubisoft Connect, GOG Galaxy, qBittorrent, VS Code, GIMP, PotPlayer, MPC-HC, HandBrake, Krita, RustDesk, foobar2000, PDF-XChange, WinMerge, CrystalDiskInfo, HWiNFO, GPU-Z, Rufus, balenaEtcher, Node.js, XAMPP, HeidiSQL, DBeaver, WireGuard.

### Round 2 results (Wine 12.0-rc2, VM, 2026-12-16/17)

**Works (window on screen), 21 programs:**
- Launchers: Steam, Epic Games Launcher, EA app, Battle.net, Ubisoft Connect, GOG Galaxy.
- Media and creative: OBS Studio, PotPlayer, HandBrake, Krita, GIMP, foobar2000.
- Internet and chat: Brave, Thunderbird, Viber, Slack (needs wine-mono), qBittorrent.
- Tools: VS Code, WinMerge, CrystalDiskInfo, HWiNFO.

**Does not work:**

| Program | Result | ROK OS offers |
|---|---|---|
| Spotify | installs; the Chromium sandbox stops it | native Spotify (Flathub), offered by rok-run |
| Opera | installer exit 3 | native Opera (Flathub), offered by rok-run |
| Signal | installer exit 2 | native Signal (Flathub), offered by rok-run |
| Adobe Reader | installer custom action stops (exit 67) | Windows Environment, offered by rok-run |

**To re-test:** MPC-HC, RustDesk, PDF-XChange, GPU-Z, Rufus, balenaEtcher, Node.js, XAMPP, HeidiSQL, DBeaver, WireGuard. Their results are not valid: the desktop session ended during the test, and the "no shortcut" fallback started the wrong program. Fixed; re-test in a clean prefix.

### Fedora Wine 11.23 (the runtime in the image), VM 2026-12-17

| Program | Proton 11 | Wine 12.0-rc2 | **Fedora Wine 11.23** |
|---|---|---|---|
| Telegram | no | works | starts, but its window stays white (VM, no GPU); native Telegram is offered |
| Zoom | no | works | **works** |
| Foxit PDF Reader | no | works | **works** |
| Git Bash | no | works | no (Git is native in ROK OS) |
| Paint.NET (MSI) | no | works | no (MSI exit 91) |
| Slack | n/a | works (wine-mono) | no (installer does not finish); native Slack is offered |

Fedora's Wine follows upstream; Wine 12.0 final (expected January 2027) brings the last three with the next image update.

**Round 2 re-test (clean prefix):** PDF-XChange, balenaEtcher, XAMPP, HeidiSQL, DBeaver and WireGuard work. MPC-HC and RustDesk do not (installer exit 53; native RustDesk is offered, and the native players are better than MPC-HC). Node.js does not install (MSI exit 67; Node.js is available natively). Rufus is not useful under Wine (it needs raw disk access; balenaEtcher works). The GPU-Z download failed.

**Round 2 total: 27 of 36 work.** Of the 9 that do not, 7 have a native app or a better place that ROK OS offers (Spotify, Opera, Signal, Slack, RustDesk, Node.js, Adobe Reader → Windows Environment).
