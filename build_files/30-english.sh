#!/usr/bin/env bash
# ROK OS is English only (owner decision 2026-12-12): remove UI translations. Keyboard layouts,
# glibc locales (regional formats: dates, numbers, currency) and spell-check dictionaries stay.
set -euo pipefail

# Size in MB of the translation dirs that exist (Fedora 45 has no Qt5; du on a missing path fails under pipefail).
translations_mb() {
    local d dirs=()
    for d in /usr/share/locale /usr/share/qt6/translations /usr/share/qt5/translations; do
        if [[ -d "${d}" ]]; then dirs+=("${d}"); fi
    done
    du -smc "${dirs[@]}" | awk 'END {print $1}'
}

before=$(translations_mb)

# gettext catalogues and KDE script translations for every language except English.
find /usr/share/locale -mindepth 1 -maxdepth 1 -type d ! -name 'en' ! -name 'en_*' ! -name 'en@*' -print0 |
    while IFS= read -r -d '' dir; do
        rm -rf "${dir}/LC_MESSAGES" "${dir}/LC_SCRIPTS"
    done
# Qt translation files.
for dir in /usr/share/qt6/translations /usr/share/qt5/translations; do
    # `if`, not `[[ ]] &&`: a missing directory (no Qt5 on Fedora 45) must not fail the loop under set -e.
    if [[ -d "${dir}" ]]; then
        find "${dir}" -name '*.qm' ! -name '*_en.qm' ! -name '*_en_*.qm' -delete
    fi
done
# Translated man pages.
find /usr/share/man -mindepth 1 -maxdepth 1 -type d ! -name 'man*' -exec rm -rf {} +

after=$(translations_mb)
echo "English only: translations ${before} MB -> ${after} MB"

# Default system language for new installs (the installer kickstart also sets it).
echo 'LANG=en_US.UTF-8' > /etc/locale.conf

# Round 4 (2026-12-16, owner: "language does not interest me, Romanian even less; optimise"): what
# is left of other languages, ~500 MB on the installed disk (the files stay in Bazzite's base layers, so
# downloads do not shrink). Tested in the image first.
# - Asian input methods (Chinese pinyin, Japanese anthy, Korean hangul, m17n, typing booster); the
#   ibus core stays (Plasma's input-method support depends on it).
# - Duplicate CJK fonts: the static Noto Sans CJK set duplicates the variable one we keep, so Chinese,
#   Japanese and Korean text on web pages and in Steam still shows; serif and mono CJK fall back to it.
# - OCR language data except English (tesseract, used by Spectacle's "extract text").
dnf5 -y remove ibus-libpinyin ibus-anthy ibus-hangul ibus-typing-booster ibus-m17n \
    google-noto-sans-cjk-fonts google-noto-serif-cjk-vf-fonts google-noto-sans-mono-cjk-vf-fonts
mapfile -t ocr < <(rpm -qa 'tesseract-langpack-*' --qf '%{NAME}\n' | grep -v '^tesseract-langpack-eng$')
if ((${#ocr[@]})); then dnf5 -y remove "${ocr[@]}"; fi
# glibc keeps a second full copy of every regional format (locale-archive.real, 223 MB) only to rebuild
# locale-archive when glibc-all-langpacks is updated in place, which never happens on an image.
rm -f /usr/lib/locale/locale-archive.real
fc-cache -f >/dev/null 2>&1 || true
echo "30-english: Asian input methods, duplicate CJK fonts, non-English OCR data and locale-archive.real removed"
