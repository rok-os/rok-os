#!/usr/bin/env bash
# ROK OS desktop defaults that cannot be done by copying files (first VM boot, 2026-12-12):
#  1. Taskbar (ROK Glass, 2026-12-15): our own panel layout template replaces Plasma's (Bazzite's pins
#     Steam, Lutris, Portal... lived there): weather left, Start + apps centred, tray right.
#  2. Colours: Plasma applies a colour scheme from the [Colors:*] groups in kdeglobals, not from the
#     ColorScheme= name alone. We merge ROKDark.colors into /etc/xdg/kdeglobals.
#  3. First-login clutter: Bazzite Portal and Steam autostart from /etc/skel, Bazzite announcements
#     from /etc/xdg/autostart. Steam comes with the Games pack; our welcome app replaces the portal.
set -euo pipefail

LAYOUT=/usr/share/plasma/layout-templates/org.kde.plasma.desktop.defaultPanel/contents/layout.js
KDEGLOBALS=/etc/xdg/kdeglobals
SCHEME=/usr/share/color-schemes/ROKDark.colors

python3 - "${LAYOUT}" "${KDEGLOBALS}" "${SCHEME}" <<'EOF'
import re
import sys

layout_path, kdeglobals_path, scheme_path = sys.argv[1:4]

# 1. Panel layout template: ours is copied over Plasma's by the overlay (10-overlay.sh). Check it is
#    still there (a plasma-desktop update could move the template).
layout = open(layout_path, encoding="utf-8").read()
if "ROK OS taskbar" not in layout:
    sys.exit(f"25-desktop: {layout_path} is not the ROK taskbar template")

# 2. Colour groups from the scheme into kdeglobals (our overlay copy already sets ColorScheme=ROKDark).
def groups(text):
    out, name = {}, None
    for line in text.splitlines():
        m = re.match(r"^\[(.+)\]\s*$", line)
        if m:
            name = m.group(1)
            out.setdefault(name, [])
        elif name is not None and line.strip():
            out[name].append(line)
    return out

scheme = groups(open(scheme_path, encoding="utf-8").read())
wanted = [g for g in scheme if g.startswith(("Colors:", "ColorEffects:")) or g == "WM"]
if not any(g.startswith("Colors:") for g in wanted):
    sys.exit(f"25-desktop: no [Colors:*] groups in {scheme_path}")
kdeglobals = open(kdeglobals_path, encoding="utf-8").read().rstrip("\n")
existing = set(groups(kdeglobals))
added = []
for g in wanted:
    if g in existing:
        continue
    kdeglobals += f"\n\n[{g}]\n" + "\n".join(scheme[g])
    added.append(g)
open(kdeglobals_path, "w", encoding="utf-8").write(kdeglobals + "\n")
print(f"25-desktop: ROK taskbar template in place; colour groups added: {', '.join(added)}")
EOF

# 3. First-login autostarts.
for f in /etc/skel/.config/autostart/bazzite-portal.desktop /etc/skel/.config/autostart/steam.desktop; do
    if [[ -e "${f}" ]]; then rm -f "${f}"; echo "25-desktop: removed ${f}"; fi
done
if [[ -e /etc/xdg/autostart/bazzite-announcement.desktop ]]; then
    printf '%s\n' "Hidden=true" >> /etc/xdg/autostart/bazzite-announcement.desktop
fi
# Terminal banner "Welcome to Bazzite" with Bazzite's support links (/usr/libexec/ublue-motd): a clean
# prompt, like a Windows terminal; our help is rok-selftest (2026-12-15).
rm -f /etc/profile.d/user-motd.sh

# 4. Task Manager: KDE's System Monitor under the name Windows users look for, opened with
#    Ctrl+Shift+Esc (Windows) as well as Meta+Esc (KDE). It starts on the Applications page
#    (/etc/xdg/systemmonitorrc), like Task Manager's process list.
TM=/usr/share/applications/org.kde.plasma-systemmonitor.desktop
if [[ ! -f "${TM}" ]]; then echo "25-desktop: ${TM} missing" >&2; exit 1; fi
sed -i -e '0,/^Name=/s/^Name=.*/Name=Task Manager/' \
       -e '/^Name\[/d' -e '/^GenericName\[/d' -e '/^Comment\[/d' -e '/^Keywords\[/d' \
       -e 's/^X-KDE-Shortcuts=.*/X-KDE-Shortcuts=Ctrl+Shift+Esc,Meta+Esc/' "${TM}"
if grep -q '^GenericName=' "${TM}"; then
    sed -i '0,/^GenericName=/s/^GenericName=.*/GenericName=System Monitor/' "${TM}"
fi
if grep -q '^Keywords=' "${TM}"; then
    sed -i '0,/^Keywords=/s/^Keywords=/Keywords=task manager;taskmgr;processes;end task;cpu;memory;/' "${TM}"
else
    sed -i '0,/^Name=/s/^Name=.*/&\nKeywords=task manager;taskmgr;processes;end task;cpu;memory;system monitor;/' "${TM}"
fi
if ! grep -q '^Name=Task Manager$' "${TM}" || ! grep -q 'Ctrl+Shift+Esc' "${TM}"; then echo "25-desktop: Task Manager patch failed" >&2; exit 1; fi
echo "25-desktop: System Monitor is Task Manager (Ctrl+Shift+Esc)"

# 5. A clean Start menu (owner, 2026-12-13): hide duplicates, developer tools, Bazzite-branded
#    links and advanced tools that our own apps (ROK Center) will cover. Only the menu entry is
#    hidden: the programs stay installed, use nothing while closed, and can be shown again with
#    Menu Editor. Kept visible: Dolphin, Konsole, KWrite (Text Editor), Spectacle, Ark, Filelight,
#    Disks, Info Center, Task Manager, System Settings, Bazaar, Steam (+ Big Picture),
#    Game Stores, Emoji Selector, Cardwire (GPU choice on laptops).
hide_app() { # hide_app <desktop file> <reason>
    local f=/usr/share/applications/$1
    [[ -f "${f}" ]] || { echo "25-desktop: (not present) $1"; return 0; }
    if grep -q '^NoDisplay=' "${f}"; then
        sed -i '0,/^NoDisplay=.*/s//NoDisplay=true/' "${f}"
    else
        sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "${f}"
    fi
    echo "25-desktop: hidden $1 ($2)"
}
hide_app io.github.ublue_os.yafti_gtk.desktop       "Bazzite Portal; ROK Center replaces it"
hide_app net.lutris.Lutris.desktop                 "Game Stores installs stores itself now (owner 2026-12-15)"
hide_app webapp-manager.desktop                     "rarely used (owner 2026-12-15)"
hide_app io.github.rfrench3.bazzite-updater.desktop "Bazzite-branded; updates are automatic (uupd), button comes with ROK Center"
hide_app bazzite-documentation.desktop              "Bazzite docs link"
hide_app discourse.desktop                          "Bazzite forum link"
hide_app bbrew.desktop                              "Homebrew GUI; developer tool, brew-setup is off"
hide_app org.kde.kdebugsettings.desktop             "developer tool"
hide_app org.kde.kjournaldbrowser.desktop           "system logs; developer tool"
hide_app kcm_krdpserver.desktop                     "KDE RDP page; it does not open the firewall, Remote Desktop settings does"
hide_app kdesystemsettings.desktop                  "duplicate of System Settings"
hide_app org.kde.kdeconnect.nonplasma.desktop       "duplicate KDE Connect entry"
hide_app org.kde.kdeconnect.sms.desktop             "duplicate KDE Connect entry"
hide_app org.kde.kfind.desktop                      "duplicate; search is in Dolphin and the Start menu"
hide_app org.kde.khelpcenter.desktop                "KDE handbook viewer"
hide_app org.kde.kmenuedit.desktop                  "advanced; right-click Start > Edit Applications still opens it"
hide_app org.kde.kwalletmanager.desktop             "advanced password-store manager"
# KRDC stays in Start under its Windows name (owner 2026-12-28: "Remote Desktop Connection" was
# missing from the program list). It costs nothing until it is opened.
krdc=/usr/share/applications/org.kde.krdc.desktop
if [[ -f "${krdc}" ]]; then
    sed -i -e '/^Name\[/d' -e '/^GenericName\[/d' -e '/^Comment\[/d' \
        -e '0,/^Name=/s|^Name=.*|Name=Remote Desktop Connection|' \
        -e '0,/^Comment=/s|^Comment=.*|Comment=Connect to a Windows PC or server (RDP) or a VNC desktop|' "${krdc}"
    grep -q '^Comment=' "${krdc}" ||
        sed -i 's|^Name=Remote Desktop Connection$|&\nComment=Connect to a Windows PC or server (RDP) or a VNC desktop|' "${krdc}"
    echo "25-desktop: shown as Remote Desktop Connection: org.kde.krdc.desktop"
fi
hide_app org.kde.krfb.desktop                       "desktop sharing server; security: not one click away"
hide_app org.kde.kate.desktop                       "programmer's editor; KWrite is the simple text editor"
hide_app com.gerbilsoft.rom-properties.rp-config.desktop "emulator ROM thumbnails settings"
hide_app input-remapper-gtk.desktop                 "service is off (35-services.sh)"
hide_app firewall-config.desktop                    "advanced; firewall is on by default"
hide_app btrfs-assistant.desktop                    "advanced snapshots tool; ROK Center will offer restore points"
hide_app waydroid-container-restart.desktop         "Waydroid troubleshooting"

# Friendlier names for what stays.
rename_app() { # rename_app <desktop file> <new name>
    local f=/usr/share/applications/$1
    [[ -f "${f}" ]] || return 0
    sed -i -e '0,/^Name=.*/s//Name='"$2"'/' -e '/^Name\[/d' "${f}"
    echo "25-desktop: $1 is now \"$2\""
}
hide_app Waydroid.desktop "full Android screen; .apk apps open on their own as normal windows"
hide_app steam.desktop                              "Steam is shown only if chosen in Welcome (Gaming profile); clean menu by default"
hide_app bazzite-steam-bpm.desktop                  "Big Picture is inside Steam; second Steam entry confused users"
rename_app org.kde.kwrite.desktop "Text Editor"
rename_app org.kde.spectacle.desktop "Screenshot"
rename_app org.kde.konsole.desktop "Terminal"

# 6. Existing users get the new look once after an update (kdedefaults + untouched old taskbar).
chmod 0755 /usr/libexec/rok/rok-look-update

# 7. Lock screen (ROK Glass, 2026-12-15): Plasma 6 takes the lock screen from the desktop shell package
#    (plasma-workspace), not from the Global Theme. We keep Plasma's own files and only swap the clock
#    for ours (RokClock.qml from the overlay: large light time, "Tuesday, December 15", glow line).
#    TEST ONLY hook: kscreenlockerrc [Greeter][LnF][General] rokTestShowPrompt=true shows the password
#    prompt at once (screenshots without pressing keys).
LS=/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
[[ -f "${LS}/RokClock.qml" ]] || { echo "25-desktop: RokClock.qml missing" >&2; exit 1; }
sed -i 's/^\(\s*\)Clock {$/\1RokClock { \/\/ ROK OS clock (build_files\/25-desktop.sh)/' "${LS}/LockScreenUi.qml"
grep -q 'RokClock {' "${LS}/LockScreenUi.qml" || { echo "25-desktop: lock screen clock patch failed" >&2; exit 1; }
sed -i 's/^\(\s*\)property bool uiVisible: false$/&\n\1Timer { interval: 1000; running: config.rokTestShowPrompt === true; onTriggered: parent.uiVisible = true } \/\/ ROK OS test hook/' "${LS}/LockScreenUi.qml"
grep -q 'ROK OS test hook' "${LS}/LockScreenUi.qml" || { echo "25-desktop: lock screen test hook patch failed" >&2; exit 1; }
sed -i 's/if (!lockScreenRoot.blockUI) {/if (!lockScreenRoot.blockUI \&\& config.rokTestShowPrompt !== true) {/' "${LS}/LockScreenUi.qml"
if ! grep -q rokTestShowPrompt "${LS}/config.xml"; then
    sed -i 's|^  </group>|    <entry name="rokTestShowPrompt" type="Bool"><default>false</default></entry>\n  </group>|' "${LS}/config.xml"
fi
echo "25-desktop: lock screen uses the ROK clock"

# 8. Sounds (ROK Glass, 2026-12-16): our sound theme "rok" (artwork/sounds.py, /etc/xdg/kdeglobals
#    [Sounds]), the startup sound on (/etc/xdg/plasma_workspace.notifyrc), and GTK apps through the
#    zz1-rok-sounds gschema override, which needs the schemas compiled again.
[[ -f /usr/share/sounds/rok/index.theme && -f /usr/share/sounds/rok/stereo/desktop-login.oga ]] \
    || { echo "25-desktop: ROK sound theme missing" >&2; exit 1; }
glib-compile-schemas /usr/share/glib-2.0/schemas
echo "25-desktop: ROK sounds and startup sound on"
