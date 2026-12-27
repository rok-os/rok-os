#!/usr/bin/env bash
# Icons: Papirus (owner 2026-12-13: "familiar for Windows users, not a copy of Windows").
# Fedora packages (signed, updated with the image), GPL-3.0 / CC-BY-SA-4.0, original artwork with
# its own style. Papirus-Dark goes with ROK Dark, Papirus-Light with ROK Light (rok-welcome switches).
# Folders recoloured blue → violet (#7e57c2, closest to the ROK accent #796cbf) the same way the
# upstream papirus-folders tool does it: by retargeting the places/ symlinks.
set -euo pipefail

dnf5 -y install papirus-icon-theme papirus-icon-theme-dark papirus-icon-theme-light

COLOR=violet
changed=0
while IFS= read -r -d '' link; do
    target=$(readlink "${link}")
    new=${target/folder-blue/folder-${COLOR}}
    new=${new/user-blue/user-${COLOR}}
    [[ "${new}" != "${target}" && -e "$(dirname "${link}")/${new}" ]] || continue
    ln -sfn "${new}" "${link}"
    changed=$((changed + 1))
done < <(find /usr/share/icons/Papirus /usr/share/icons/Papirus-Dark /usr/share/icons/Papirus-Light \
            -path '*/places/*' -type l -print0)
(( changed > 100 )) || { echo "27-icons: only ${changed} folder icons recoloured; Papirus layout changed?" >&2; exit 1; }
[[ "$(readlink /usr/share/icons/Papirus/48x48/places/folder.svg)" == "folder-${COLOR}.svg" ]]

# Papirus draws .exe files (application-x-ms-dos-executable and friends) with the Windows flag
# (distributor-logo-windows / windows95). No Microsoft artwork in our UI: those file types get the
# neutral program icon (also rok-run's fallback for Windows programs without an icon of their own).
win=0
while IFS= read -r -d '' link; do
    case "$(basename "$(readlink "${link}")")" in
        distributor-logo-windows.svg|windows95.svg)
            ln -sfn application-x-executable.svg "${link}"; win=$((win + 1)) ;;
    esac
done < <(find /usr/share/icons/Papirus /usr/share/icons/Papirus-Dark /usr/share/icons/Papirus-Light \
            -path '*/mimetypes/*' -type l -print0)
(( win > 0 )) || { echo "27-icons: no .exe icon pointing at the Windows logo; Papirus layout changed?" >&2; exit 1; }
[[ "$(readlink /usr/share/icons/Papirus/48x48/mimetypes/application-x-ms-dos-executable.svg)" == application-x-executable.svg ]]

for t in Papirus Papirus-Dark Papirus-Light; do
    gtk-update-icon-cache -f -q "/usr/share/icons/${t}" || true
done
echo "27-icons: Papirus installed, ${changed} folder icons → ${COLOR}"
