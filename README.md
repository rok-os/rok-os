<p align="center"><img src="artwork/logo.svg" width="96" alt="ROK OS"></p>

# ROK OS

A free, Linux-based desktop for gamers, homes and small businesses who want to leave Windows — clean, secure, English only, and good-looking from the first boot. Built on [Bazzite](https://bazzite.gg) (Fedora Atomic, Universal Blue) as a signed bootc image: updates are atomic and every update can be rolled back from the boot menu.

> Status: early development (phase 0–1 of `docs/PLAN.md`). Not ready for daily use.

## Images

| Image | For |
|---|---|
| `ghcr.io/rok-os/rok-os` | AMD and Intel graphics |
| `ghcr.io/rok-os/rok-os-nvidia` | NVIDIA graphics |

Tags: `:testing` (every build of `main`), `:latest` (promoted after testing on real PCs), date tags for rollback.

Switch an existing Bazzite install: `sudo bootc switch ghcr.io/rok-os/rok-os:testing` and reboot.

## Repository

- `Containerfile`, `build_files/` — the image build (numbered steps), `build_files/branding.env` holds the name.
- `system_files/` — files copied into the image.
- `artwork/` — palette, logo, wallpaper generator (`python artwork/build.py`).
- `rok/` — our own tools (`rok-selftest` so far).
- `docs/` — plan, decisions, design, testing, progress.

## Licence

GPL-3.0-or-later (`LICENSE`). Based on `ublue-os/image-template` (Apache-2.0, `LICENSE.image-template`). ROK OS is not affiliated with Universal Blue or Bazzite.
