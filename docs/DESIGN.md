# ROK OS — visual identity

Owner goal (2026-12-12): **superb graphics, user friendly, English only.** This file is the reference for every screen a user sees. Sources and generators live in `artwork/`; run `python artwork/build.py` after changing anything there (outputs are committed under `system_files/`).

## Principles

1. **One look from power button to desktop.** Boot splash, login, lock screen, splash, desktop and our apps share the same colours, mark and font. No screen falls back to a default theme.
2. **Calm and premium.** Deep violet-tinted darks, one accent colour, soft light, no clutter. Effects only where they help (blur behind panels and menus, gentle animations).
3. **As close to Windows 11 as possible, but more futuristic** (owner 2026-12-15). A floating glass taskbar: Start and apps in the centre, weather on the left, tray and clock on the right. Wide caption buttons on the right. Win, Alt+Tab and Win+E work as expected. ROK Glass adds blur and a violet→cyan light line. All artwork is ours (`artwork/theme.py`); no Microsoft artwork.
4. **Readable first.** Text contrast at least WCAG AA (4.5:1) on every surface in both themes (checked: lowest is light inactive text on the header 4.6:1, selected text 4.6:1). Inter at 10 pt for the UI.
5. **Light and dark.** Dark is the default; light is equally finished, never an afterthought.

## Palette (`artwork/palette.json`)

The accent ramp is the ROK IT brand, the same one Rokit Suite uses, so the OS and the apps feel like one family.

| Token | Dark | Light | Use |
|---|---|---|---|
| Accent | `#968ae0` | `#776abb` | focus rings, active controls, progress, links |
| Selection | `#7369bf` | `#776abb` | background behind selected (white) text — 4.6:1 |
| Window | `#1c1b24` | `#e6e4ef` | window backgrounds |
| View | `#16151d` | `#ffffff` | lists, editors, text fields |
| Header | `#22212b` | `#d9d6e7` | title bars, toolbars |
| Button | `#2a2935` | `#f7f6fb` | buttons |
| Text | `#ecebf5` | `#1d1b29` | normal text |
| Inactive text | `#a19eb5` | `#5e5b74` | secondary text |
| Positive / Neutral / Negative | `#43c58f` / `#f2b24c` / `#f0606f` | `#1d8558` / `#a96500` / `#d23a4c` | status |
| Boot | `#121118` | — | Plymouth, KSplash, first frame of login |

Accent ramp 100–900: `#f5f4ff #e7e5fe #d2cefd #b5abfc #968ae0 #796cbf #5d5294 #423a6a #2b2741`.

## Mark

A brilliant-cut gem seen from above: outer hexagon, a table hexagon offset toward the light (top left), twelve triangular facets shaded by how they face the light. Generated (`artwork/build.py`, `gem_facets`) so the logo, the wallpaper stone and future artwork share one geometry.

- `logo.svg` — colour (accent 400 → 800), works on light and dark.
- `logo-mono.svg` — white facets at varying opacity, for dark surfaces (boot splash, OSD).
- Installed as the `rok-logo` icon (os-release `LOGO=rok-logo`) and in `/usr/share/rok/branding/`.
- Wordmark: **ROK OS**, Inter SemiBold, letter-spacing 0.06 em.

## Typography

- UI: **Inter** 10 pt (menus 10, toolbars 9, smallest 8). Window titles Inter SemiBold.
- Monospace: **Fira Code** 10 pt (11 in Konsole).
- Documents: Carlito / Caladea installed so Office files keep their layout.

## Wallpaper

`artwork/wallpaper.html`: the gem floating right of centre in soft violet and blue light, with fine grain so gradients never band. Light and dark variants in one Plasma wallpaper package (`/usr/share/wallpapers/ROK`, `images/` and `images_dark/`) at 3840×2160, 2560×1600 and 3440×1440; Plasma picks the closest size and switches with the colour scheme. JPEG quality 93 (about 0.4–0.8 MB each).

## Surfaces

| Surface | How | File |
|---|---|---|
| Boot splash (Plymouth) | spinner theme, ROK mono mark + wordmark, background `#121118` | `system_files/usr/share/plymouth/themes/spinner/watermark.png`, `build_files/20-branding.sh`, initramfs rebuilt in `90-initramfs.sh` |
| Login (Plasma Login) | dark wallpaper | `system_files/usr/lib/plasmalogin/defaults.conf` |
| Plasma splash | mark fades in, wordmark, thin accent progress bar | `look-and-feel/org.rokos.desktop/contents/splash/Splash.qml` |
| Desktop | Global Theme `org.rokos.desktop`: Plasma style **ROK Glass** (`desktoptheme/rok`), ROKDark/ROKLight, Papirus icons, ROK wallpaper | `system_files/etc/xdg/kdeglobals`, `plasmarc`, look-and-feel package, generator `artwork/theme.py` |
| Window borders | Aurorae **ROK Dark / ROK Light**: title bar in the header colour, 46×32 caption buttons (close hover red→magenta), soft shadow, glow line on the active window | `system_files/usr/share/aurorae/themes/ROK-*`, `/etc/xdg/kwinrc` |
| Lock screen | dark wallpaper | `system_files/etc/xdg/kscreenlockerrc` |
| Terminal | Konsole profile "ROK" | `system_files/usr/share/konsole/ROK.*` |
| GTK apps | Breeze, Inter, dark preferred | `system_files/etc/xdg/gtk-{3,4}.0/settings.ini` |
| About this System | ROK logo and name | `system_files/etc/xdg/kcm-about-distrorc` |
| Apps (Qt) | Kvantum **ROK Glass** (ROKGlassDark / ROKGlass): 5 px rounded controls, violet→cyan line on the focused field and the active tab, gradient checks and progress, thin scroll bars, see-through menus | `system_files/usr/share/Kvantum/ROKGlass*`, generator `artwork/kvantum.py` |
| Dark / light switch | "Appearance" app and Welcome, both through `rok-look-apply` | `/usr/bin/rok-appearance`, `/usr/libexec/rok/rok-look-apply` |
| Taskbar / Start menu | floating 48 px full-width glass bar: **ROK Start** and pins (browser, files, Bazaar, settings) on the left (owner 2026-12-16); weather, tray and clock on the right. ROK Start: search, Pinned grid, All apps A–Z, Recommended, user + power | `layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js`, `kicker-extra-favoritesrc` |

## Still to design

- Installer (Anaconda) artwork and the first-boot welcome app (`rok-center`, Kirigami, this palette).
- Light-mode login/lock (currently always the dark wallpaper — it reads well on every screen).
- Sounds: theme **rok** (`/usr/share/sounds/rok`, generator `artwork/sounds.py`). Soft glass tones from D major pentatonic, synthesised (no samples). Startup sound on; logout off; missing events fall back to Ocean.
- GTK title bars (our apps): 32 px bar, square 46×32 caption buttons, Close rose gradient #f0506a→#c8327e on hover (`/usr/share/rok/gtk/titlebar.css`).
- Check every surface in the VM with screenshots (see `docs/TESTING.md`).
